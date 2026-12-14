import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../l10n/app_l10n.dart';
import '../state/app_state.dart';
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
    final email = _email.text.trim();
    final err = await AppScope.of(context).authenticate(
      email: email,
      password: _password.text,
      name: _name.text.trim(),
      signUp: true,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err == 'confirm_email') {
      Navigator.pushReplacementNamed(context, AppRoutes.verifyEmail,
          arguments: email);
      return;
    }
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
              title: context.tr('signup_title'),
              subtitle: context.tr('signup_sub'),
            ),
            const SizedBox(height: 20),
            FrizaTextField(
              label: context.tr('full_name'),
              controller: _name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: Validators.required,
            ),
            const SizedBox(height: 14),
            FrizaTextField(
              label: context.tr('email_address'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            FrizaTextField(
              label: context.tr('password'),
              controller: _password,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: Validators.password,
            ),
            const SizedBox(height: 6),
            Text(context.tr('password_rules'),
                style: TextStyle(
                  fontSize: 9.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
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
                Expanded(
                  child: Text(
                    context.tr('agree_terms'),
                    style: const TextStyle(fontSize: 9.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FrizaButton(
              label: context.tr('create_my_account'),
              onPressed: _agreed ? _submit : null,
              loading: _loading,
            ),
            const SizedBox(height: 16),
            Center(child: SocialAuthRow(dividerText: context.tr('or_join'))),
            const SizedBox(height: 14),
            Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.login),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    children: [
                      TextSpan(text: context.tr('already_member')),
                      TextSpan(
                          text: context.tr('login'),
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
