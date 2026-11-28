import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/friza_button.dart';
import '../widgets/friza_text_field.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    // TODO: Supabase.instance.client.auth.resetPasswordForEmail(_email.text.trim())
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Reset link sent')));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Password recovery',
      showSkip: false,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.key_outlined, color: AppColors.forest, size: 22),
            ),
            const SizedBox(height: 18),
            const AuthTitle(
              title: 'Let\u2019s get you\nback in.',
              subtitle:
                  'Enter the email linked to your account. We\u2019ll send a secure password reset link.',
            ),
            const SizedBox(height: 22),
            FrizaTextField(
              label: 'Email address',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 18),
            FrizaButton(label: 'Send reset link', onPressed: _send, loading: _loading),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.mail_outline, size: 16, color: AppColors.forest),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('A little inbox check',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        SizedBox(height: 2),
                        Text(
                          'Check your spam folder if the email hasn\u2019t arrived after a few minutes.',
                          style: TextStyle(fontSize: 10, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: RedLink('Back to log in',
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.login, (r) => r.settings.name == AppRoutes.welcome)),
            ),
          ],
        ),
      ),
    );
  }
}
