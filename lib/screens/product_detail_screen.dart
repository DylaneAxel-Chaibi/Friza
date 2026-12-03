import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'welcome_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Item item;
  const ProductDetailScreen({super.key, required this.item});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _msg = TextEditingController();
  int _page = 0;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msg.text.trim();
    if (text.isEmpty) return;
    final s = AppScope.of(context);
    if (!await requireAuth(context)) return;
    if (!mounted) return;
    s.sendMessage(s.openConversation(widget.item), text);
    _msg.clear();
    FocusScope.of(context).unfocus();
    toast(context, 'Message sent to ${widget.item.seller}');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final item = widget.item;
    final fav = s.favorites.contains(item.id);
    final canBuy = !item.mine && !item.sold;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
            child: Row(children: [
              IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
              Avatar(name: item.seller, path: item.sellerAvatar, radius: 18),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.seller, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Row(children: [
                  const Icon(Icons.star, size: 14, color: Color(0xFFF5A623)),
                  const SizedBox(width: 3),
                  Text('${item.sellerRating} · ${item.sellerReviews} reviews', style: const TextStyle(color: C.muted, fontSize: 12)),
                ]),
              ]),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 0.95,
                  child: Stack(fit: StackFit.expand, children: [
                    PageView.builder(
                      itemCount: item.photos.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => NetImage(url: item.photos[i], icon: item.icon),
                    ),
                    if (item.sold)
                      Container(
                        color: Colors.black.withAlpha(110),
                        alignment: Alignment.center,
                        child: const Text('SOLD', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 4)),
                      ),
                  ]),
                ),
              ),
              if (item.photos.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < item.photos.length; i++)
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? C.coral : C.line),
                      ),
                  ]),
                ),
              Row(children: [
                IconButton(
                  icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? C.coral : C.text),
                  onPressed: () async {
                    if (await requireAuth(context)) s.toggleFavorite(item);
                  },
                ),
                Text('${item.likes}', style: const TextStyle(fontWeight: FontWeight.w600)),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => showCommentsSheet(context, item),
                ),
                Text('${item.comments}', style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: 'https://friza.app/item/${item.id}'));
                    toast(context, 'Link copied');
                  },
                ),
              ]),
              Text(dzd(item.price), style: const TextStyle(color: C.coral, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(item.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Size ${item.size} · ${item.condition}${item.brand.isEmpty ? '' : ' · ${item.brand}'}', style: const TextStyle(color: C.muted)),
              if (item.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(item.description, style: const TextStyle(height: 1.4)),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  _kv('Brand', item.brand.isEmpty ? '—' : item.brand),
                  _kv('Color', item.color.isEmpty ? '—' : item.color),
                  _kv('Condition', item.condition),
                  _kv('Location', item.location),
                  _kv('Posted', item.posted, last: true),
                ]),
              ),
              if (canBuy) ...[
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: TextField(controller: _msg, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Send a message to ${item.seller}'))),
                  const SizedBox(width: 8),
                  IconButton.filled(style: IconButton.styleFrom(backgroundColor: C.coral, minimumSize: const Size(52, 52)), icon: const Icon(Icons.send, size: 20), onPressed: _send),
                ]),
              ],
            ]),
          ),
          Container(
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.line))),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: canBuy
                ? Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => showOfferDialog(context, item), child: const Text('Make an offer'))),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: () => showBuyDialog(context, item), child: const Text('Buy now'))),
                  ])
                : SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Center(child: Text(item.sold ? 'This item has been sold' : 'This is your listing', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600))),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _kv(String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          Text(k, style: const TextStyle(color: C.muted)),
          const Spacer(),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
