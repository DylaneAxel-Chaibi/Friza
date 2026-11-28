import 'package:flutter/material.dart';

import 'screens/login_screen.dart';
import 'screens/password_recovery_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/verify_email_screen.dart';
import 'screens/welcome_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const login = '/login';
  static const signup = '/signup';
  static const verifyEmail = '/verify-email'; // arguments: String email
  static const passwordRecovery = '/password-recovery';
  static const home = '/home';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page;
    switch (settings.name) {
      case welcome:
        page = const WelcomeScreen();
        break;
      case login:
        page = const LoginScreen();
        break;
      case signup:
        page = const SignupScreen();
        break;
      case verifyEmail:
        page = VerifyEmailScreen(email: (settings.arguments as String?) ?? '');
        break;
      case passwordRecovery:
        page = const PasswordRecoveryScreen();
        break;
      case home:
        page = const _HomePlaceholder();
        break;
      case splash:
      default:
        page = const SplashScreen();
    }
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}

/// Replace with your real home / feed screen.
class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Home')));
}
