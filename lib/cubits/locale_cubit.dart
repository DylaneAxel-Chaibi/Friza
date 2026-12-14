import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../db/friza_db.dart';
import '../services/notification_service.dart';

/// Persists the UI language in SQLite and keeps MaterialApp in sync.
///
/// Supported: English (`en`), French (`fr`), Arabic (`ar`, RTL), and Kabyle
/// (`kab`, Taqbaylit in Latin script). Any unknown code falls back to English.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._db, Locale initial) : super(_normalize(initial));

  final FrizaDb _db;

  /// Language codes the app itself can translate through [AppL10n].
  static const supported = ['en', 'fr', 'ar', 'kab'];
  static const fallback = 'en';

  /// Locales understood by Flutter's built-in Material/Cupertino delegates.
  /// Kabyle is intentionally excluded: the app strings still use `kab`, while
  /// framework widgets fall back to French. This avoids release-mode grey
  /// ErrorWidget boxes caused by unsupported delegate locales.
  static const supportedLocales = [
    Locale('en'),
    Locale('fr'),
    Locale('ar'),
  ];

  String get code => state.languageCode;
  bool get isRtl => code == 'ar';
  TextDirection get direction => isRtl ? TextDirection.rtl : TextDirection.ltr;

  static Locale _normalize(Locale locale) =>
      Locale(supported.contains(locale.languageCode) ? locale.languageCode : fallback);

  Future<void> set(String code) async {
    final next = supported.contains(code) ? code : fallback;
    if (next != state.languageCode) emit(Locale(next));
    await _db.setSetting('locale', next);
  }

  Future<void> toggleRtl() => set(isRtl ? 'en' : 'ar');

  Future<bool> notificationsOn() => _db.getBool('notifications');

  Future<void> setNotifications(bool on) async {
    NotificationService.instance.enabled = on;
    await _db.setBool('notifications', on);
  }
}
