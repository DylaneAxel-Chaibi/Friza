import 'package:flutter/material.dart';
import '../l10n/app_l10n.dart';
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
        backgroundColor: Theme.of(ctx).colorScheme.surface,
        shape: _dialogShape,
        title: Text(ctx.tr('make_offer')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.tr('listed_at', {'price': dzd(item.price)}), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(suffixText: 'DZD', errorText: error),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v == null || v <= 0) {
                setS(() => error = ctx.tr('err_amount'));
                return;
              }
              Navigator.pop(ctx, v);
            },
            child: Text(ctx.tr('send_offer')),
          ),
        ],
      ),
    ),
  );
  if (amount == null) return;
  if (!context.mounted) return;
  final c = conv ?? s.openConversation(item);
  try {
    await s.sendOffer(c, amount);
    if (context.mounted) toast(context, context.tr('offer_sent', {'price': dzd(amount), 'name': item.seller}));
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message failed: $e')));
  }
}

/// Cash on handover: confirming creates an order and marks the item sold.
Future<void> showBuyDialog(BuildContext context, Item item) async {
  final s = AppScope.of(context);
  if (!await requireAuth(context)) return;
  if (!context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      shape: _dialogShape,
      title: Text(ctx.tr('confirm_purchase')),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 4),
        Text(dzd(item.price), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 14),
        _line(Icons.payments_outlined, ctx.tr('pay_cash')),
        _line(Icons.place_outlined, ctx.tr('meet_in', {'seller': item.seller, 'place': item.locationLabel})),
        _line(Icons.verified_user_outlined, ctx.tr('check_before_pay')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('confirm'))),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await s.placeOrder(item);
    if (context.mounted) {
      toast(context, context.tr('order_placed'));
      Navigator.pop(context);
    }
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order failed: $e')));
  }
}

Widget _line(IconData i, String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [Icon(i, size: 18, color: C.muted), const SizedBox(width: 8), Expanded(child: Text(t))]),
    );

void showCommentsSheet(BuildContext context, Item item) {
  final s = AppScope.of(context);
  final ctrl = TextEditingController();
  var started = false;
  var loading = true;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      if (!started) {
        started = true;
        s.loadComments(item).then((_) {
          if (ctx.mounted) setS(() => loading = false);
        });
      }
      final list = s.commentsFor(item);
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ctx.tr('comments_title', {'n': '${item.comments}'}), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: loading && list.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator(color: C.coral)),
                    )
                  : list.isEmpty
                      ? Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(ctx.tr('empty_comments'), style: const TextStyle(color: C.muted))))
                      : ListView(shrinkWrap: true, children: [
                          for (final c in list)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Avatar(name: c.author, radius: 16),
                              title: Text(c.author, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(c.text),
                              trailing: c.createdAt == null
                                  ? null
                                  : Text(
                                      '${c.createdAt!.hour.toString().padLeft(2, '0')}:${c.createdAt!.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(color: C.muted, fontSize: 11),
                                    ),
                            ),
                        ]),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: ctx.tr('add_comment')))),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: C.coral),
                icon: const Icon(Icons.send, size: 18),
                onPressed: () async {
                  final text = ctrl.text.trim();
                  if (text.isEmpty) return;
                  if (!await requireAuth(ctx)) return;
                  ctrl.clear();
                  try {
                    await s.addComment(item, text);
                    if (ctx.mounted) setS(() {});
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('Comment failed: $e')),
                      );
                    }
                  }
                },
              ),
            ]),
          ]),
        ),
      );
    }),
  );
}
