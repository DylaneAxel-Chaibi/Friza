import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../l10n/app_l10n.dart';
import '../state/app_state.dart';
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
    final err = await AppScope.of(context).authenticate(
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.tr(err))));
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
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
            AuthTitle(
              title: context.tr('login_title'),
              subtitle: context.tr('login_sub'),
            ),
            const SizedBox(height: 22),
            FrizaTextField(
              label: context.tr('email_address'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            FrizaTextField(
              label: context.tr('password'),
              controller: _password,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: Validators.loginPassword,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: RedLink(context.tr('forgot_password'),
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.passwordRecovery)),
            ),
            const SizedBox(height: 8),
            FrizaButton(label: context.tr('login'), onPressed: _submit, loading: _loading),
            const SizedBox(height: 18),
            Center(child: SocialAuthRow(dividerText: context.tr('or_continue'))),
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.signup),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    children: [
                      TextSpan(text: context.tr('new_to_friza')),
                      TextSpan(
                          text: context.tr('create_an_account'),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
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
