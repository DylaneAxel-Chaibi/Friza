import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../db/friza_db.dart';

/// Persists the user's light/dark theme preference in SQLite.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._db, ThemeMode initial) : super(initial);

  final FrizaDb _db;
  static const _key = 'dark_mode';

  bool get isDark => state == ThemeMode.dark;

  Future<void> toggle() => setDark(!isDark);

  Future<void> setDark(bool dark) async {
    emit(dark ? ThemeMode.dark : ThemeMode.light);
    await _db.setBool(_key, dark);
  }
}
