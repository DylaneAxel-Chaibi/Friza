import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'seller_profile_screen.dart';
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
  bool _loadedComments = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedComments) return;
    _loadedComments = true;
    AppScope.of(context).loadComments(widget.item);
  }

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
    final sentText = context.tr('message_sent', {'name': widget.item.seller});
    try {
      await s.sendMessage(s.openConversation(widget.item), text);
      if (!mounted) return;
      _msg.clear();
      FocusScope.of(context).unfocus();
      toast(context, sentText);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message failed: $e')));
    }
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
              const BackButton(),
              GestureDetector(
                onTap: () => openSeller(context, item),
                child: Avatar(name: item.seller, path: item.sellerAvatar, radius: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => openSeller(context, item),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(item.seller, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                      if (item.mine) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: C.leaf.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                          child: Text(context.tr('your_profile'), style: const TextStyle(color: C.leaf, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ]),
                    Text(
                      item.sellerReviews == 0
                          ? context.tr('no_reviews_yet')
                          : context.tr('reviews_count', {'rating': '${item.sellerRating}', 'count': '${item.sellerReviews}'}),
                      style: const TextStyle(color: C.muted, fontSize: 12),
                    ),
                  ]),
                ),
              ),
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
                        child: Text(context.tr('sold_badge'), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 4)),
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
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _page
                                ? C.coral
                                : Theme.of(context).dividerColor),
                      ),
                  ]),
                ),
              Row(children: [
                IconButton(
                  icon: Icon(
                      fav ? Icons.favorite : Icons.favorite_border,
                      color: fav
                          ? C.coral
                          : Theme.of(context).colorScheme.onSurface),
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
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text('Comments (${item.comments})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
                if (item.mine)
                  TextButton.icon(
                    onPressed: _deleteListing,
                    icon: const Icon(Icons.delete_outline, color: C.coral),
                    label: const Text("Supprimer l'annonce", style: TextStyle(color: C.coral)),
                  ),
              ]),
              for (final comment in s.commentsFor(item))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: InkWell(
                    onTap: comment.userId.isEmpty ? null : () => _openCommentProfile(comment, s),
                    child: Avatar(name: comment.author, radius: 18),
                  ),
                  title: InkWell(
                    onTap: comment.userId.isEmpty ? null : () => _openCommentProfile(comment, s),
                    child: Text(comment.author, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  subtitle: Text(comment.text),
                  trailing: (comment.userId == s.sellerId || item.sellerId == s.sellerId)
                      ? IconButton(
                          tooltip: 'Delete comment',
                          icon: const Icon(Icons.delete_outline, size: 20, color: C.muted),
                          onPressed: () => _deleteComment(comment),
                        )
                      : null,
                ),
              Text(dzd(item.price), style: const TextStyle(color: C.coral, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(item.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                item.brand.isEmpty
                    ? context.tr('size_line', {'size': item.size, 'condition': context.trCond(item.condition)})
                    : context.tr('size_line_brand', {'size': item.size, 'condition': context.trCond(item.condition), 'brand': item.brand}),
                style: const TextStyle(color: C.muted),
              ),
              if (item.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(item.description, style: const TextStyle(height: 1.4)),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  _kv(context.tr('brand'), item.brand.isEmpty ? '—' : item.brand),
                  _kv(context.tr('color'), item.color.isEmpty ? '—' : item.color),
                  _kv(context.tr('condition'), context.trCond(item.condition)),
                  _kv(context.tr('location'), item.locationLabel),
                  _kv(context.tr('posted'), context.trWhen(item.posted), last: true),
                ]),
              ),
              if (item.latitude != null && item.longitude != null) ...[
                const SizedBox(height: 14),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                      child: Row(children: [
                        const Icon(Icons.location_on_outlined, color: C.coral, size: 18),
                        const SizedBox(width: 6),
                        Expanded(child: Text(item.locationLabel, style: const TextStyle(fontWeight: FontWeight.w700))),
                      ]),
                    ),
                    SizedBox(
                      height: 180,
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(item.latitude!, item.longitude!),
                          initialZoom: 13,
                          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                          onTap: (_, __) => openMeetupMap(context, item),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.friza',
                          ),
                          MarkerLayer(markers: [
                            Marker(
                              point: LatLng(item.latitude!, item.longitude!),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_pin, color: C.coral, size: 38),
                            ),
                          ]),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(12, 6, 12, 8),
                      child: Text('© OpenStreetMap contributors', style: TextStyle(color: C.muted, fontSize: 11)),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openMeetupMap(context, item),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: Text(context.tr('meetup_map')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => contactSeller(context, item),
                    icon: const Icon(Icons.chat, size: 18),
                    label: Text(context.tr('whatsapp')),
                  ),
                ),
              ]),
              if (canBuy) ...[
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: TextField(controller: _msg, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: context.tr('send_message_hint', {'name': item.seller})))),
                  const SizedBox(width: 8),
                  IconButton.filled(style: IconButton.styleFrom(backgroundColor: C.coral, minimumSize: const Size(52, 52)), icon: const Icon(Icons.send, size: 20), onPressed: _send),
                ]),
              ],
            ]),
          ),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: canBuy
                ? Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => showOfferDialog(context, item), child: Text(context.tr('make_offer')))),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: () => showBuyDialog(context, item), child: Text(context.tr('buy_now')))),
                  ])
                : SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Center(child: Text(item.sold ? context.tr('item_sold') : context.tr('your_listing'), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600))),
                  ),
          ),
        ]),
      ),
    );
  }

  Future<void> _openCommentProfile(Comment comment, AppState s) async {
    if (comment.userId == s.sellerId) {
      s.update(() => s.tab = 3);
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => SellerProfileScreen(
      sellerId: comment.userId,
      sellerName: comment.author,
    )));
  }

  Future<void> _deleteListing() async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Supprimer l'annonce ?"),
      content: const Text('Cette action supprimera définitivement cette annonce.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer'))],
    ));
    if (confirmed != true || !mounted) return;
    final success = await AppScope.of(context).deleteListing(widget.item);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      toast(context, 'Impossible de supprimer cette annonce.');
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Supprimer ce commentaire ?'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer'))],
    ));
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.of(context).deleteComment(widget.item, comment);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de supprimer le commentaire : $e')),
        );
      }
    }
  }

  Widget _kv(String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(children: [
          Text(k, style: const TextStyle(color: C.muted)),
          const Spacer(),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
