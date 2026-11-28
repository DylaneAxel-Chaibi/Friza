import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFFF9F6F0);
  static const beige = Color(0xFFEFECE6);
  static const line = Color(0xFFE3DED3);
  static const coral = Color(0xFFE53945);
  static const text = Color(0xFF1E1E1E);
  static const muted = Color(0xFF757575);
  static const leaf = Color(0xFF3E9B5B);
}

ThemeData buildTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const btnText = TextStyle(fontWeight: FontWeight.w700, fontSize: 15);
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.coral)
        .copyWith(primary: C.coral, onPrimary: Colors.white, surface: C.bg),
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: C.text,
      titleTextStyle: TextStyle(color: C.text, fontSize: 18, fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.beige,
      hintStyle: const TextStyle(color: C.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.coral,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.coral,
        side: const BorderSide(color: C.coral, width: 1.5),
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: btnText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.coral)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: C.coral.withAlpha(28),
      height: 68,
    ),
  );
}
