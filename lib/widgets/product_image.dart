import 'dart:io';
import 'package:flutter/material.dart';
import '../theme.dart';

/// Renders a network URL, a blob: URL (web picks) or a local file path.
class ProductImageWidget extends StatelessWidget {
  final String path;
  final IconData icon;
  final BoxFit fit;
  const ProductImageWidget({super.key, required this.path, this.icon = Icons.checkroom, this.fit = BoxFit.cover});

  bool get _remote => path.startsWith('http') || path.startsWith('blob:');

  Widget _placeholder() => Container(
        color: C.beige,
        alignment: Alignment.center,
        child: Icon(icon, size: 40, color: C.coral.withAlpha(120)),
      );

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return _placeholder();
    if (_remote) {
      return Image.network(
        path,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (c, child, p) => p == null ? child : _placeholder(),
        errorBuilder: (c, e, s) => _placeholder(),
      );
    }
    return Image.file(
      File(path),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 900, // keeps full-res camera photos light in memory
      errorBuilder: (c, e, s) => _placeholder(),
    );
  }
}