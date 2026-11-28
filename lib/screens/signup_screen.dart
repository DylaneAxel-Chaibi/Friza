import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/friza_button.dart';
import '../widgets/friza_logo.dart';
import '../widgets/friza_text_field.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _agreed = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    // TODO: Supabase.instance.client.auth.signUp(email:..., password:...)
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pushNamed(context, AppRoutes.verifyEmail, arguments: _email.text.trim());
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
              title: 'waiting for you',
              subtitle: 'A fresh wardrobe. A lighter footprint.',
            ),
            const SizedBox(height: 20),
            FrizaTextField(
              label: 'Full name',
              controller: _name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: (v) => Validators.required(v, 'Full name'),
            ),
            const SizedBox(height: 14),
            FrizaTextField(
              label: 'Email address',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            FrizaTextField(
              label: 'Password',
              controller: _password,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.password,
            ),
            const SizedBox(height: 6),
            const Text('Use 8+ characters, with a letter and a number.',
                style: TextStyle(fontSize: 9.5, color: AppColors.muted)),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _agreed,
                    activeColor: AppColors.forest,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
                    onChanged: (v) => setState(() => _agreed = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "I agree to Friza's Terms of Service and Privacy Policy.",
                    style: TextStyle(fontSize: 9.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FrizaButton(
              label: 'Create my account',
              onPressed: _agreed ? _submit : null,
              loading: _loading,
            ),
            const SizedBox(height: 16),
            const Center(child: SocialAuthRow(dividerText: 'or join with')),
            const SizedBox(height: 14),
            Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.login),
                child: const Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 11, color: AppColors.ink),
                    children: [
                      TextSpan(text: 'Already part of Friza? '),
                      TextSpan(
                          text: 'Log in',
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
