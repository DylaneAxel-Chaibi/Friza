import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFFF9F6F0);
  static const beige = Color(0xFFEFECE6);
  static const line = Color(0xFFE3DED3);
  static const coral = Color(0xFFF0525E);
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

ThemeData buildDarkTheme() {
  const darkBg = Color(0xFF121212);
  const darkSurface = Color(0xFF1E1E1E);
  const darkField = Color(0xFF262626);
  const darkLine = Color(0xFF2E2E32);
  const darkText = Color(0xFFF3F4F6);
  const darkMuted = Color(0xFF9CA3AF);
  const darkCoral = Color(0xFFF0525E);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const btnText = TextStyle(fontWeight: FontWeight.w700, fontSize: 15);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: darkCoral,
      brightness: Brightness.dark,
    ).copyWith(
      primary: darkCoral,
      onPrimary: Colors.white,
      surface: darkSurface,
      onSurface: darkText,
      onSurfaceVariant: darkMuted,
      secondary: darkMuted,
      onSecondary: darkText,
      surfaceContainerLow: darkSurface,
      surfaceContainer: darkSurface,
      surfaceContainerHighest: darkField,
      outline: darkLine,
    ),
    scaffoldBackgroundColor: darkBg,
    cardColor: darkSurface,
    dividerColor: darkLine,
    textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: darkText,
          displayColor: darkText,
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: darkBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: darkText,
      titleTextStyle: TextStyle(color: darkText, fontSize: 18, fontWeight: FontWeight.w700),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: darkSurface,
      contentTextStyle: TextStyle(color: darkText),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: darkSurface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: darkCoral.withAlpha(42),
      height: 68,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: darkSurface,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: darkField,
      selectedColor: darkCoral.withAlpha(42),
      side: const BorderSide(color: darkLine),
      labelStyle: const TextStyle(color: darkText),
      secondaryLabelStyle: const TextStyle(color: darkText),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkField,
      hintStyle: const TextStyle(color: darkMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: darkCoral,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: darkCoral,
        side: const BorderSide(color: darkCoral, width: 1.5),
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: btnText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: darkCoral)),
  );
}
