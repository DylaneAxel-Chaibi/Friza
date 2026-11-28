import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/welcome_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

final _dialogShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));

Future<void> showOfferDialog(BuildContext context, Item item, {Conversation? conv}) async {
  final s = AppScope.of(context);
  if (!await requireAuth(context)) return;
  if (!context.mounted) return;
  final ctrl = TextEditingController(text: (item.price * 0.9).round().toString());
  String? error;
  final amount = await showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: Colors.white,
        shape: _dialogShape,
        title: const Text('Make an offer'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Listed at ${dzd(item.price)}', style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(suffixText: 'DZD', errorText: error),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v == null || v <= 0) {
                setS(() => error = 'Enter a valid amount');
                return;
              }
              Navigator.pop(ctx, v);
            },
            child: const Text('Send offer'),
          ),
        ],
      ),
    ),
  );
  if (amount == null) return;
  final c = conv ?? s.openConversation(item);
  s.sendMessage(c, 'Offer: ${dzd(amount)}', offer: amount);
  if (context.mounted) toast(context, 'Offer of ${dzd(amount)} sent to ${item.seller}');
}

/// V1 uses cash on handover: confirming creates an order and marks the item sold.
Future<void> showBuyDialog(BuildContext context, Item item) async {
  final s = AppScope.of(context);
  if (!await requireAuth(context)) return;
  if (!context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: _dialogShape,
      title: const Text('Confirm purchase'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 4),
        Text(dzd(item.price), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 14),
        _line(Icons.payments_outlined, 'Pay in cash at handover'),
        _line(Icons.place_outlined, 'Meet ${item.seller} in ${item.location}'),
        _line(Icons.verified_user_outlined, 'Check the item before you pay'),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
      ],
    ),
  );
  if (ok != true) return;
  s.placeOrder(item);
  if (context.mounted) {
    toast(context, 'Order placed! Find it in Profile > My orders');
    Navigator.pop(context);
  }
}

Widget _line(IconData i, String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [Icon(i, size: 18, color: C.muted), const SizedBox(width: 8), Expanded(child: Text(t))]),
    );

void showCommentsSheet(BuildContext context, Item item) {
  final s = AppScope.of(context);
  final ctrl = TextEditingController();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      final list = s.commentsFor(item);
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Comments (${item.comments})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: list.isEmpty
                ? const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No comments yet. Be the first!', style: TextStyle(color: C.muted))))
                : ListView(shrinkWrap: true, children: [
                    for (final c in list)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Avatar(name: c.author, radius: 16),
                        title: Text(c.author, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(c.text),
                      ),
                  ]),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Add a comment...'))),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: C.coral),
              icon: const Icon(Icons.send, size: 18),
              onPressed: () async {
                final text = ctrl.text.trim();
                if (text.isEmpty) return;
                if (!await requireAuth(ctx)) return;
                s.addComment(item, text);
                ctrl.clear();
                setS(() {});
              },
            ),
          ]),
        ]),
      );
    }),
  );
}
