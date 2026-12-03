import 'package:flutter/material.dart';
import '../models/models.dart';
import '../screens/product_detail_screen.dart';
import '../theme.dart';
import 'product_image.dart';

void toast(BuildContext c, String m) {
  final sm = ScaffoldMessenger.of(c);
  sm.hideCurrentSnackBar();
  sm.showSnackBar(SnackBar(
    content: Text(m),
    behavior: SnackBarBehavior.floating,
    backgroundColor: C.text,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ));
}

/// Lowercase coral wordmark with a green leaf accent on the 'i'.
class FrizaLogo extends StatelessWidget {
  final double size;
  const FrizaLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: C.coral, letterSpacing: -1, height: 1);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text('fr', style: style),
      Stack(clipBehavior: Clip.none, children: [
        Text('\u0131', style: style),
        Positioned(top: -size * 0.14, left: -size * 0.1, child: Icon(Icons.eco, size: size * 0.42, color: C.leaf)),
      ]),
      Text('za', style: style),
    ]);
  }
}

class Avatar extends StatelessWidget {
  final String name;
  final double radius;
  final String? path;
  const Avatar({super.key, required this.name, this.radius = 18, this.path});

  static const _palette = [Color(0xFFE53945), Color(0xFF3E9B5B), Color(0xFFE0A030), Color(0xFF5B7FD6), Color(0xFF9C5BD6)];

  @override
  Widget build(BuildContext context) {
    if (path != null && path!.isNotEmpty) {
      return ClipOval(child: SizedBox(width: radius * 2, height: radius * 2, child: ProductImageWidget(path: path!)));
    }
    final n = name.trim().isEmpty ? '?' : name.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: _palette[n.codeUnitAt(0) % _palette.length],
      child: Text(n[0].toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: radius * 0.9)),
    );
  }
}

/// Network image with a colored placeholder + clothing icon fallback (never crashes offline).
class NetImage extends StatelessWidget {
  final String url;
  final IconData icon;
  final BoxFit fit;
  const NetImage({super.key, required this.url, this.icon = Icons.checkroom, this.fit = BoxFit.cover});

  Widget _placeholder() => Container(
        color: C.beige,
        alignment: Alignment.center,
        child: Icon(icon, size: 40, color: C.coral.withAlpha(120)),
      );

  @override
  Widget build(BuildContext context) => Image.network(
        url,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (c, child, p) => p == null ? child : _placeholder(),
        errorBuilder: (c, e, s) => _placeholder(),
      );
}

class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  const Pill({super.key, required this.label, required this.selected, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16, vertical: compact ? 6 : 9),
          decoration: BoxDecoration(
            color: selected ? C.coral : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? C.coral : C.line),
          ),
          child: Text(label,
              style: TextStyle(color: selected ? Colors.white : C.text, fontWeight: FontWeight.w600, fontSize: compact ? 12 : 13)),
        ),
      );
}

class ProductCard extends StatelessWidget {
  final Item item;
  final double aspect;
  const ProductCard({super.key, required this.item, this.aspect = 0.85});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(item: item))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: aspect,
            child: Stack(fit: StackFit.expand, children: [
              NetImage(url: item.photos.isNotEmpty ? item.photos.first : '', icon: item.icon),
              if (item.sold)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: C.text, borderRadius: BorderRadius.circular(8)),
                    child: const Text('SOLD', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(235), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('❤️ ${item.likes}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('💬 ${item.comments}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 2),
        Text(dzd(item.price), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 16),
      ]),
    );
  }
}

/// Two-column masonry: alternating image heights.
class MasonryGrid extends StatelessWidget {
  final List<Item> items;
  const MasonryGrid({super.key, required this.items});

  static const _aspects = [0.8, 1.05, 0.95, 0.75];

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.search_off, size: 44, color: C.muted),
            SizedBox(height: 8),
            Text('Nothing here yet', style: TextStyle(color: C.muted)),
          ]),
        ),
      );
    }
    final left = <Widget>[];
    final right = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final card = ProductCard(item: items[i], aspect: _aspects[i % _aspects.length]);
      (i.isEven ? left : right).add(card);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(children: left)),
      const SizedBox(width: 12),
      Expanded(child: Column(children: right)),
    ]);
  }
}
