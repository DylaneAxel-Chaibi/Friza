import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Text-based wordmark. Swap the body for `SvgPicture.asset(...)` /
/// `Image.asset(...)` once you have the final logo file.
class FrizaLogo extends StatelessWidget {
  const FrizaLogo({
    super.key,
    this.size = 26,
    this.color = AppColors.red,
    this.serif = false,
  });

  final double size;
  final Color color;
  final bool serif;

  @override
  Widget build(BuildContext context) {
    final style = serif
        ? GoogleFonts.dmSerifDisplay(fontSize: size, color: color, height: 1)
        : GoogleFonts.plusJakartaSans(
            fontSize: size,
            color: color,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            height: 1,
          );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Text('friza', style: style),
        // small leaf over the "i"
        Positioned(
          left: size * (serif ? 0.5 : 0.62),
          top: -size * 0.12,
          child: Icon(Icons.eco, size: size * 0.28, color: AppColors.forest),
        ),
      ],
    );
  }
}
