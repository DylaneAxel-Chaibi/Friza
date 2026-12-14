import 'package:flutter/material.dart';
import '../l10n/app_l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(flex: 3),
            const FrizaLogo(size: 64),
            const SizedBox(height: 12),
            Text(context.tr('welcome_tagline'), style: const TextStyle(color: C.muted, fontSize: 15)),
            const Spacer(flex: 3),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(context.tr('welcome_title'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => showAuthSheet(context), child: Text(context.tr('login_or_signup')))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton(onPressed: s.continueAsGuest, child: Text(context.tr('continue_guest')))),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}

Future<void> showAuthSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AuthSheet(),
    );

/// Returns true when the user is logged in (prompting login for guests).
Future<bool> requireAuth(BuildContext context) async {
  final s = AppScope.of(context);
  if (s.loggedIn) return true;
  await showAuthSheet(context);
  return s.loggedIn;
}

class _AuthSheet extends StatefulWidget {
  const _AuthSheet();
  @override
  State<_AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<_AuthSheet> {
  bool _signUp = false;
  bool _busy = false;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_signUp && _name.text.trim().isEmpty) return setState(() => _error = context.tr('err_enter_name'));
    if (!_email.text.contains('@')) return setState(() => _error = context.tr('err_valid_email'));
    if (_pass.text.length < 6) return setState(() => _error = context.tr('err_password_short'));
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.of(context).authenticate(
      email: _email.text.trim(),
      password: _pass.text,
      name: _name.text.trim(),
      signUp: _signUp,
    );
    if (!mounted) return;
    if (err != null) {
      return setState(() {
        _busy = false;
        _error = context.tr(err);
      });
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          top: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(child: FrizaLogo(size: 32)),
          const SizedBox(height: 16),
          Row(children: [
            Pill(label: context.tr('login'), selected: !_signUp, onTap: () => setState(() => _signUp = false)),
            const SizedBox(width: 8),
            Pill(label: context.tr('signup'), selected: _signUp, onTap: () => setState(() => _signUp = true)),
          ]),
          const SizedBox(height: 16),
          if (_signUp) ...[
            TextField(controller: _name, decoration: InputDecoration(hintText: context.tr('full_name'))),
            const SizedBox(height: 10),
          ],
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(hintText: context.tr('email'))),
          const SizedBox(height: 10),
          TextField(controller: _pass, obscureText: true, decoration: InputDecoration(hintText: context.tr('password'))),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: C.coral))),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? context.tr('please_wait') : (_signUp ? context.tr('create_account') : context.tr('login'))),
            ),
          ),
        ]),
        ),
      ),
    );
  }
}