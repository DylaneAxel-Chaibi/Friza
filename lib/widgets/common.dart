import 'dart:io';

import 'package:flutter/material.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../screens/product_detail_screen.dart';
import '../screens/seller_profile_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'product_image.dart';

void toast(BuildContext c, String m) {
  final sm = ScaffoldMessenger.of(c);
  sm.hideCurrentSnackBar();
  sm.showSnackBar(SnackBar(
    content: Text(m),
    behavior: SnackBarBehavior.floating,
    backgroundColor: Theme.of(c).colorScheme.inverseSurface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ));
}

/// Lowercase coral wordmark with a green leaf accent on the 'i'.
class FrizaLogo extends StatelessWidget {
  final double size;
  const FrizaLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: C.coral,
        letterSpacing: -1,
        height: 1);
    // Force LTR so the `fr` + `i` + `za` fragments are never visually
    // reordered into "zaifr" when the surrounding app is RTL (Arabic).
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('fr', style: style),
        Stack(clipBehavior: Clip.none, children: [
          Text('\u0131', style: style),
          Positioned(
              top: -size * 0.14,
              left: -size * 0.1,
              child: Icon(Icons.eco, size: size * 0.42, color: C.leaf)),
        ]),
        Text('za', style: style),
      ]),
    );
  }
}

class Avatar extends StatelessWidget {
  final String name;
  final double radius;
  final String? path;
  const Avatar({super.key, required this.name, this.radius = 18, this.path});

  static const _palette = [
    Color(0xFFE53945),
    Color(0xFF3E9B5B),
    Color(0xFFE0A030),
    Color(0xFF5B7FD6),
    Color(0xFF9C5BD6)
  ];

  @override
  Widget build(BuildContext context) {
    if (path != null && path!.isNotEmpty) {
      return ClipOval(
          child: SizedBox(
              width: radius * 2,
              height: radius * 2,
              child: ProductImageWidget(path: path!)));
    }
    final n = name.trim().isEmpty ? '?' : name.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: _palette[n.codeUnitAt(0) % _palette.length],
      child: Text(n[0].toUpperCase(),
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.9)),
    );
  }
}

/// Network image with a colored placeholder + clothing icon fallback (never crashes offline).
class NetImage extends StatelessWidget {
  final String url;
  final IconData icon;
  final BoxFit fit;
  const NetImage(
      {super.key,
      required this.url,
      this.icon = Icons.checkroom,
      this.fit = BoxFit.cover});

  Widget _placeholder(BuildContext context) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(icon, size: 40, color: C.coral.withAlpha(120)),
      );

  @override
  Widget build(BuildContext context) {
    final clean = url.trim();
    if (clean.isEmpty) return _placeholder(context);
    // Remote (http/https) URLs are rendered with Image.network; a local file
    // is only used when the string is not an http(s) URL and the file
    // really exists on disk.
    final lower = clean.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return Image.network(
        clean,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (c, child, p) => p == null ? child : _placeholder(context),
        errorBuilder: (c, e, s) => _placeholder(context),
      );
    }
    final file = File(clean);
    if (!file.existsSync()) return _placeholder(context);
    return Image.file(
      file,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 900, // keeps full-res camera photos light in memory
      errorBuilder: (c, e, s) => _placeholder(context),
    );
  }
}

class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  const Pill(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.compact = false});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16, vertical: compact ? 6 : 9),
        decoration: BoxDecoration(
          color: selected ? primary : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: selected ? primary : Theme.of(context).dividerColor),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 12 : 13)),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Item item;
  final double aspect;
  const ProductCard({super.key, required this.item, this.aspect = 1});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => ProductDetailScreen(item: item))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: aspect,
            child: Stack(fit: StackFit.expand, children: [
              NetImage(
                  url: item.photos.isNotEmpty ? item.photos.first : '',
                  icon: item.icon),
              if (item.sold)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                    child: Text(context.tr('sold_badge'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: Theme.of(context).cardColor.withAlpha(235),
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Builder(builder: (context) {
                      final liked = AppScope.of(context).isLiked(item.id);
                      return Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(liked ? Icons.favorite : Icons.favorite_border,
                            size: 15, color: liked ? C.coral : C.muted),
                        const SizedBox(width: 4),
                        Text('${item.likes}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ]);
                    }),
                    const SizedBox(width: 8),
                    Text('💬 ${item.comments}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        if (item.seller.isNotEmpty)
          GestureDetector(
            onTap: () => openSeller(context, item),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(children: [
                Avatar(name: item.seller, path: item.sellerAvatar, radius: 9),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(item.seller,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
        Text(item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 2),
        Text(dzd(item.price),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: C.coral, fontWeight: FontWeight.w800, fontSize: 14)),
      ]),
    );
  }
}

/// Uniform two-column product grid with identical card heights per row.
class MasonryGrid extends StatelessWidget {
  final List<Item> items;
  const MasonryGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.search_off, size: 44, color: C.muted),
            const SizedBox(height: 8),
            Text(context.tr('empty_feed'),
                style: const TextStyle(color: C.muted)),
          ]),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.62,
      ),
      itemBuilder: (_, i) => ProductCard(item: items[i], aspect: 1),
    );
  }
}
