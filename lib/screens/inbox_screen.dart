import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/backend_service.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';
import 'product_detail_screen.dart';
import 'seller_profile_screen.dart';
import '../l10n/app_l10n.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  int _seg = 0;
  bool _synced = false;
  bool _accountInitialized = false;
  String? _activeUid;
  int _notificationRequest = 0;
  RealtimeChannel? _channel;
  RealtimeChannel? _notificationsChannel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_fetchNotifications(AppScope.of(context)));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    final client = BackendService.instance.client;
    if (!_synced && BackendService.instance.isReady && client != null) {
      _synced = true;
      s.refreshMessages();
      _channel = client
          .channel('inbox-messages')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'messages',
            callback: (_) {
              if (mounted) AppScope.of(context).refreshMessages();
            },
          )
          .subscribe();
    }

    final uid = client?.auth.currentUser?.id;
    if (!_accountInitialized || uid != _activeUid) {
      final hadAccount = _accountInitialized;
      _accountInitialized = true;
      _activeUid = uid;
      _notificationsChannel?.unsubscribe();
      _notificationsChannel = null;
      if (uid == null) {
        s.clearNotificationState();
      } else if (client != null && BackendService.instance.isReady) {
        _notificationsChannel = client
            .channel('inbox-notifications:$uid')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: uid,
              ),
              callback: (_) {
                if (mounted) unawaited(_fetchNotifications(s));
              },
            )
            .subscribe();
        if (hadAccount) unawaited(_fetchNotifications(s));
      }
    }
  }

  Future<void> _fetchNotifications(AppState s) async {
    final request = ++_notificationRequest;
    if (!BackendService.instance.isReady) {
      s.clearNotificationState();
      return;
    }
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) {
      s.replaceNotificationsFromRows(const [], userId: null);
      return;
    }
    try {
      final rows = await client
          .from('notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);
      if (!mounted || request != _notificationRequest || client.auth.currentUser?.id != uid) return;
      s.replaceNotificationsFromRows(
        List<Map<String, dynamic>>.from(rows),
        userId: uid,
      );
    } catch (error) {
      debugPrint('Inbox notification query failed for $uid: $error');
      if (!mounted || request != _notificationRequest) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Notifications indisponibles : $error')));
    }
  }

  @override
  void dispose() {
    _notificationRequest++;
    _channel?.unsubscribe();
    _notificationsChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _openNotification(BuildContext context, AppState s, AppNotification n) async {
    s.markNotificationRead(n);
    final ref = n.referenceId;
    if (ref == null || ref.isEmpty) return;

    if (n.type == 'like' ||
        n.type == 'comment' ||
        n.type == 'order' ||
        n.type == 'new_listing' ||
        n.type == 'offer' ||
        n.type == 'cash_handover' ||
        n.type == 'offer_accepted' ||
        n.type == 'offer_declined') {
      var item = s.items.where((candidate) => candidate.id == ref).firstOrNull;
      if (item == null) {
        await s.syncRemote();
        if (!context.mounted) return;
        item = s.items.where((candidate) => candidate.id == ref).firstOrNull;
      }
      if (item != null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(item: item!)),
        );
      }
    } else if (n.type == 'message') {
      var conversation = s.conversations.where((c) => c.id == ref).firstOrNull;
      if (conversation == null) {
        await s.refreshMessages();
        if (!context.mounted) return;
        conversation = s.conversations.where((c) => c.id == ref).firstOrNull;
      }
      if (conversation != null) {
        s.markRead(conversation);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(conv: conversation!)),
        );
      } else {
        setState(() => _seg = 0);
      }
    } else if (n.type == 'follow') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SellerProfileScreen(sellerId: ref, sellerName: ''),
        ),
      );
    }
  }

  Future<void> _clearAllNotifications(AppState s) async {
    if (s.notifications.isEmpty) return;
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tout supprimer ?'),
        content: const Text('Cette action supprimera toutes vos notifications.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Tout supprimer')),
        ],
      ),
    );
    if (clear == true && mounted) await s.clearNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final unreadMsgs = s.conversations.fold<int>(0, (a, c) => a + c.unread);
    final unreadNotifs = s.notifications.where((n) => !n.read).length;
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
          child: Row(children: [
            Expanded(
              child: Text(
                _seg == 1 ? context.tr('notifications') : context.tr('inbox_title'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            if (_seg == 1 && s.notifications.isNotEmpty)
              TextButton(onPressed: () => _clearAllNotifications(s), child: const Text('Tout supprimer')),
          ]),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            _segment(context.tr('messages'), 0, unreadMsgs),
            _segment(context.tr('notifications'), 1, unreadNotifs),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(child: _seg == 0 ? _messages(s) : _notifications(s)),
      ]),
    );
  }

  Widget _segment(String label, int i, int badge) {
    final sel = _seg == i;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _seg = i);
          if (i == 1) unawaited(_fetchNotifications(AppScope.of(context)));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? Theme.of(context).cardColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: sel ? [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 6)] : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: sel ? C.coral : C.muted)),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              CircleAvatar(radius: 9, backgroundColor: C.coral, child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _messages(AppState s) {
    if (s.conversations.isEmpty) {
      return RefreshIndicator(
        onRefresh: s.refreshMessages,
        child: ListView(children: [
          const SizedBox(height: 160),
          Center(child: Text(context.tr('empty_inbox'), style: const TextStyle(color: C.muted))),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: s.refreshMessages,
      child: ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: s.conversations.length,
      itemBuilder: (context, i) {
        final c = s.conversations[i];
        final last = c.messages.isEmpty ? context.tr('say_hello') : c.last.text;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: GestureDetector(
            onTap: c.item.mine ? null : () => openSeller(context, c.item),
            child: Avatar(name: c.otherName, path: c.otherAvatar, radius: 24),
          ),
          title: Text(c.otherName, style: TextStyle(fontWeight: c.unread > 0 ? FontWeight.w800 : FontWeight.w600)),
          subtitle: Text(
            last,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.unread > 0
                  ? Theme.of(context).colorScheme.onSurface
                  : C.muted,
            ),
          ),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (c.unread > 0) ...[
              CircleAvatar(radius: 10, backgroundColor: C.coral, child: Text('${c.unread}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 44,
                height: 44,
                child: NetImage(
                  url: c.item.photos.isNotEmpty ? c.item.photos.first : '',
                  icon: c.item.icon,
                ),
              ),
            ),
          ]),
          onTap: () {
            s.markRead(c);
            Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: c)));
          },
        );
      },
      ),
    );
  }

  Widget _notifications(AppState s) {
    if (s.notifications.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _fetchNotifications(s),
        child: ListView(children: [
          const SizedBox(height: 160),
          Center(
            child: Text(
              context.tr('empty_notifications'),
              style: const TextStyle(color: C.muted),
            ),
          ),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _fetchNotifications(s),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: s.notifications.length,
        itemBuilder: (context, i) {
          final n = s.notifications[i];
          return Dismissible(
            key: ValueKey(n.id ?? '${n.type}-${n.time}-${n.text}-$i'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              color: Colors.red,
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            onDismissed: (_) => s.deleteNotification(n),
            child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            leading: CircleAvatar(radius: 22, backgroundColor: C.coral.withAlpha(28), child: Icon(n.icon, color: C.coral, size: 22)),
            title: Text(
              n.title.isNotEmpty ? n.title : n.text,
              style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w700),
            ),
            subtitle: Text(
              [if (n.body.isNotEmpty) n.body, if (n.time.isNotEmpty) n.time].join(' · '),
              style: const TextStyle(color: C.muted),
            ),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (!n.read) const CircleAvatar(radius: 5, backgroundColor: C.coral),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => s.deleteNotification(n),
              ),
            ]),
            onTap: () => _openNotification(context, s, n),
            ),
          );
        },
      ),
    );
  }
}
