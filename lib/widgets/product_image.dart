import 'dart:io';

import 'package:flutter/material.dart';
import '../theme.dart';

/// Renders a public http(s) Storage URL with a clean placeholder, or a local
/// file only when it really exists on disk. Never treats a purgeable cache
/// path as a displayable image after it has been uploaded.
class ProductImageWidget extends StatelessWidget {
  final String path;
  final IconData icon;
  final BoxFit fit;
  const ProductImageWidget({super.key, required this.path, this.icon = Icons.checkroom, this.fit = BoxFit.cover});

  Widget _placeholder(BuildContext context) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(icon, size: 40, color: C.coral.withAlpha(120)),
      );

  @override
  Widget build(BuildContext context) {
    final clean = path.trim();
    if (clean.isEmpty) return _placeholder(context);
    final lower = clean.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return Image.network(
        clean,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        filterQuality: FilterQuality.medium,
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
