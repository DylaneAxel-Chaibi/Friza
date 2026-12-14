import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_routes.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/listings_cubit.dart';
import 'cubits/locale_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'db/friza_db.dart';
import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'services/backend_service.dart';
import 'services/fcm_service.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await FrizaDb.open();
  await BackendService.instance.init(); // never throws
  NotificationService.instance.enabled = await db.getBool('notifications');
  await FcmService.instance.initialize();
  final auth = AuthCubit(db, await db.loadProfile() ?? AuthCubit.defaultUser)
    ..restoreSession();
  final listings = ListingsCubit(db, auth);
  await listings.load();
  final savedLocale = await db.getSetting('locale') ?? 'en';
  final locale = LocaleCubit(
    db,
    Locale(LocaleCubit.supported.contains(savedLocale) ? savedLocale : 'en'),
  );
  final isDark = await db.getBool('dark_mode', fallback: false);
  final theme = ThemeCubit(db, isDark ? ThemeMode.dark : ThemeMode.light);
  NotificationService.instance.onPush = listings.pushNotification;
  runApp(FrizaApp(auth: auth, listings: listings, locale: locale, theme: theme));
}

class FrizaApp extends StatelessWidget {
  const FrizaApp({
    super.key,
    required this.auth,
    required this.listings,
    required this.locale,
    required this.theme,
  });

  final AuthCubit auth;
  final ListingsCubit listings;
  final LocaleCubit locale;
  final ThemeCubit theme;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<ListingsCubit>.value(value: listings),
          BlocProvider<LocaleCubit>.value(value: locale),
          BlocProvider<ThemeCubit>.value(value: theme),
        ],
        child: AppScope(
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) => BlocBuilder<LocaleCubit, Locale>(
              builder: (context, locale) {
                // Flutter's Material/Cupertino delegates do not ship a `kab`
                // locale. Keep the app language as Kabyle (AppL10n reads
                // LocaleCubit.state) but let framework widgets use French, which
                // prevents release-mode ErrorWidget grey boxes on BackButton,
                // TextField, DropdownButtonFormField, etc.
                final materialLocale =
                    locale.languageCode == 'kab' ? const Locale('fr') : locale;
                return MaterialApp(
                  title: 'Friza',
                  debugShowCheckedModeBanner: false,
                  scaffoldMessengerKey: messengerKey,
                  theme: buildTheme(),
                  darkTheme: buildDarkTheme(),
                  themeMode: themeMode,
                  locale: materialLocale,
                  supportedLocales: const [
                    Locale('en'),
                    Locale('fr'),
                    Locale('ar'),
                  ],
                  localizationsDelegates: const [
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  builder: (context, child) => Directionality(
                    textDirection: locale.languageCode == 'ar'
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: child ?? const SizedBox.shrink(),
                  ),
                  home: const _Root(),
                  onGenerateRoute: AppRoutes.onGenerateRoute,
                );
              },
            ),
          ),
        ),
      );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return (s.loggedIn || s.guest) ? const Shell() : const WelcomeScreen();
  }
}
