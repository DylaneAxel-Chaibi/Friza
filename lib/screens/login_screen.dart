import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/friza_button.dart';
import '../widgets/friza_logo.dart';
import '../widgets/friza_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    // TODO: Supabase.instance.client.auth.signInWithPassword(...)
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FrizaLogo(size: 26),
            const SizedBox(height: 22),
            const AuthTitle(
              title: 'Hey, welcome back.',
              subtitle: 'Your favourites are waiting for you.',
            ),
            const SizedBox(height: 22),
            FrizaTextField(
              label: 'Email address',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            FrizaTextField(
              label: 'Password',
              controller: _password,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: Validators.loginPassword,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: RedLink('Forgot password?',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.passwordRecovery)),
            ),
            const SizedBox(height: 8),
            FrizaButton(label: 'Log in', onPressed: _submit, loading: _loading),
            const SizedBox(height: 18),
            const Center(child: SocialAuthRow(dividerText: 'or continue with')),
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.signup),
                child: const Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 11, color: AppColors.ink),
                    children: [
                      TextSpan(text: 'New to Friza? '),
                      TextSpan(
                          text: 'Create an account',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
