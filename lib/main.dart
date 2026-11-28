import 'package:flutter/material.dart';
import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() => runApp(const FrizaApp());

class FrizaApp extends StatefulWidget {
  const FrizaApp({super.key});
  @override
  State<FrizaApp> createState() => _FrizaAppState();
}

class _FrizaAppState extends State<FrizaApp> {
  final AppState _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        state: _state,
        child: MaterialApp(
          title: 'Friza',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const _Root(),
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
