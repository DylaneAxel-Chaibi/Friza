import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../l10n/app_l10n.dart';
import '../services/backend_service.dart';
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
    final err =
        await BackendService.instance.resetPassword(_email.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(err ?? context.tr('reset_sent')),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: context.tr('recovery_title'),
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
            AuthTitle(
              title: context.tr('recovery_heading'),
              subtitle: context.tr('recovery_sub'),
            ),
            const SizedBox(height: 22),
            FrizaTextField(
              label: context.tr('email_address'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 18),
            FrizaButton(label: context.tr('send_reset'), onPressed: _send, loading: _loading),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.mail_outline, size: 16, color: AppColors.forest),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('inbox_check'),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('inbox_check_body'),
                          style: const TextStyle(fontSize: 10, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: RedLink(context.tr('back_login'),
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.login, (r) => r.settings.name == AppRoutes.welcome)),
            ),
          ],
        ),
      ),
    );
  }
}
