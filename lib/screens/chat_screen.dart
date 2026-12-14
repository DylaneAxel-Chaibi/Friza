import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'product_detail_screen.dart';
import 'seller_profile_screen.dart';
import '../l10n/app_l10n.dart';

class ChatScreen extends StatefulWidget {
  final Conversation conv;
  const ChatScreen({super.key, required this.conv});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _reviewCtrl = TextEditingController();
  final _scroll = ScrollController();
  RealtimeChannel? _channel;
  RealtimeChannel? _ordersChannel;
  bool _started = false;
  bool _handoverBusy = false;
  bool _reviewBusy = false;
  int _rating = 5;
  final Set<String> _reviewChecks = {};
  final Set<String> _reviewedOrders = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = AppScope.of(context);
    s.refreshMessages();
    unawaited(s.refreshOrders());
    final client = BackendService.instance.client;
    final appState = s;
    if (BackendService.instance.isReady && client != null) {
      _channel = client
          .channel('messages:${widget.conv.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'messages',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'thread_id',
              value: widget.conv.id,
            ),
            callback: (_) {
              if (mounted) appState.refreshMessages();
            },
          )
          .subscribe();
      _ordersChannel = client
          .channel('chat-orders:${widget.conv.item.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'listing_id',
              value: widget.conv.item.id,
            ),
            callback: (_) {
              if (!mounted) return;
              appState.refreshOrders();
              appState.refreshMessages();
            },
          )
          .subscribe();
    }
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    _ordersChannel?.unsubscribe();
    _ctrl.dispose();
    _reviewCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    try {
      await AppScope.of(context).sendMessage(widget.conv, text);
      _ctrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message failed: $e')),
        );
      }
    }
  }

  Future<void> _respondToOffer(ChatMessage message, String status) async {
    try {
      await AppScope.of(context).respondToOffer(widget.conv, message, status);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Offer update failed: $e')),
        );
      }
    }
  }

  bool _isCompleted(Order order) =>
      order.status.toLowerCase() == 'bought' ||
      order.status.toLowerCase() == 'completed';

  Order? _threadOrder(List<Order> orders, String listingId, String userId, String otherId, {required bool seller}) {
    for (final order in orders) {
      if (order.item.id != listingId) continue;
      if (seller
          ? order.sellerId == userId && order.buyerId == otherId
          : order.buyerId == userId && order.sellerId == otherId) {
        return order;
      }
    }
    return null;
  }

  void _ensureReviewCheck(AppState s, Order? order) {
    if (order == null || !_isCompleted(order) || !_reviewChecks.add(order.id)) return;
    unawaited(s.hasReviewedOrder(order.id).then((reviewed) {
      if (!mounted) return;
      setState(() {
        if (reviewed) _reviewedOrders.add(order.id);
      });
    }));
  }

  Future<void> _confirmHandover(AppState s, Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('cash_handover_confirm_title')),
        content: Text(context.tr('cash_handover_confirm_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('cash_handover')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _handoverBusy = true);
    try {
      await s.confirmCashHandover(order, widget.conv);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Handover failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _handoverBusy = false);
    }
  }

  Future<void> _submitReview(AppState s, Order order) async {
    if (_reviewBusy) return;
    setState(() => _reviewBusy = true);
    try {
      await s.submitReview(
        order: order,
        rating: _rating,
        comment: _reviewCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _reviewedOrders.add(order.id));
      _reviewCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('review_submitted'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Review failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _reviewBusy = false);
    }
  }

  Widget _reviewCard(AppState s, Order order) => Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.coral.withValues(alpha: 0.35)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('leave_seller_review'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _rating = star),
                icon: Icon(star <= _rating ? Icons.star : Icons.star_border, color: const Color(0xFFF5A623)),
              ),
          ]),
          TextField(
            controller: _reviewCtrl,
            maxLines: 2,
            decoration: InputDecoration(hintText: context.tr('review_comment_hint')),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _reviewBusy ? null : () => _submitReview(s, order),
              child: _reviewBusy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(context.tr('submit_review')),
            ),
          ),
        ]),
      );

  String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); // rebuild on new messages and order state
    final c = widget.conv;
    final item = c.item;
    final userId = BackendService.instance.user?.id ?? '';
    final isSeller = userId == item.sellerId;
    final order = _threadOrder(s.orders, item.id, userId, c.otherId ?? '', seller: isSeller);
    final canOffer = !isSeller && item.status.toLowerCase() == 'active' && order == null;
    _ensureReviewCheck(s, isSeller ? null : order);
    final showReview = !isSeller &&
        order != null &&
        _isCompleted(order) &&
        _reviewChecks.contains(order.id) &&
        !_reviewedOrders.contains(order.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: item.mine || c.other.isEmpty
              ? null
              : () => openSeller(context, item),
          child: Row(children: [
            Avatar(name: c.otherName, path: c.otherAvatar, radius: 16),
            const SizedBox(width: 10),
            Flexible(
              child: Text(c.otherName,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      ),
      body: Column(children: [
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(item: item))),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: NetImage(
                    url: item.photos.isNotEmpty ? item.photos.first : '',
                    icon: item.icon,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
        Text(dzd(item.price), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w800)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: C.muted),
            ]),
          ),
        ),
        if (isSeller && order != null &&
            (order.status.toLowerCase() == 'awaiting_handover' ||
             order.status.toLowerCase() == 'confirmed' ||
             order.status.toLowerCase() == 'awaiting cash handover'))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _handoverBusy ? null : () => _confirmHandover(s, order),
                style: FilledButton.styleFrom(backgroundColor: C.leaf, minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.handshake_outlined),
                label: _handoverBusy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(context.tr('cash_handover')),
              ),
            ),
          ),
        Expanded(
          child: c.messages.isEmpty && !showReview
              ? Center(child: Text(context.tr('empty_chat'), style: const TextStyle(color: C.muted)))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: c.messages.length + (showReview ? 1 : 0),
                  itemBuilder: (_, i) => i < c.messages.length
                      ? _bubble(context, c.messages[i])
                      : _reviewCard(s, order!),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 8),
            child: Row(children: [
              if (canOffer)
                IconButton(
                  tooltip: context.tr('make_offer'),
                  icon: const Icon(Icons.local_offer_outlined, color: C.coral),
                  onPressed: () => showOfferDialog(context, item, conv: c),
                ),
              Expanded(child: TextField(controller: _ctrl, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: context.tr('message_hint')))),
              const SizedBox(width: 8),
              IconButton.filled(style: IconButton.styleFrom(backgroundColor: C.coral, minimumSize: const Size(48, 48)), icon: const Icon(Icons.send, size: 20), onPressed: _send),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage m) {
    final me = m.fromMe;
    final fg = me ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: me ? C.coral : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(me ? 18 : 4),
            bottomRight: Radius.circular(me ? 4 : 18),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (m.offer != null) ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.local_offer, size: 14, color: fg),
              const SizedBox(width: 6),
              Text(context.tr('offer_badge'), style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
            ]),
            const SizedBox(height: 2),
            Text(dzd(m.offer!), style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w800)),
            if (!me && m.offerStatus == 'pending')
              Row(mainAxisSize: MainAxisSize.min, children: [
                TextButton(
                  onPressed: () => _respondToOffer(m, 'accepted'),
                  child: const Text('Accept', style: TextStyle(color: Colors.white)),
                ),
                TextButton(
                  onPressed: () => _respondToOffer(m, 'declined'),
                  child: const Text('Decline', style: TextStyle(color: Colors.white)),
                ),
              ])
            else if (m.offerStatus != null)
              Text(m.offerStatus!, style: TextStyle(color: fg.withAlpha(170), fontSize: 11)),
          ] else
            Text(m.text, style: TextStyle(color: fg, fontSize: 15)),
          const SizedBox(height: 4),
          Text(_time(m.time), style: TextStyle(color: fg.withAlpha(170), fontSize: 10)),
        ]),
      ),
    );
  }
}
