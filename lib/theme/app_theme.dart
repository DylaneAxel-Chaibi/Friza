import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const red = Color(0xFFE63946);
  static const cream = Color(0xFFF6F1EA);
  static const ink = Color(0xFF1A1A1A);
  static const muted = Color(0xFF6E6A66);
  static const mint = Color(0xFFE3EFE6);
  static const forest = Color(0xFF2F5D3F);
  static const fieldBorder = Color(0xFFE9E2D8);
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.red,
        primary: AppColors.red,
        surface: AppColors.cream,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
    );
  }
}
