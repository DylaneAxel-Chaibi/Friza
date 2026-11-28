import 'package:flutter/material.dart';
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
            const Text('Give great clothes a second life.', style: TextStyle(color: C.muted, fontSize: 15)),
            const Spacer(flex: 3),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Hey, welcome back', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => showAuthSheet(context), child: const Text('Log in or sign up'))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton(onPressed: s.continueAsGuest, child: const Text('Continue as Guest'))),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _AuthSheet(),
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

  void _submit() {
    if (_signUp && _name.text.trim().isEmpty) return setState(() => _error = 'Enter your name');
    if (!_email.text.contains('@')) return setState(() => _error = 'Enter a valid email');
    if (_pass.text.length < 4) return setState(() => _error = 'Password must be at least 4 characters');
    AppScope.of(context).logIn();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(child: FrizaLogo(size: 32)),
          const SizedBox(height: 16),
          Row(children: [
            Pill(label: 'Log in', selected: !_signUp, onTap: () => setState(() => _signUp = false)),
            const SizedBox(width: 8),
            Pill(label: 'Sign up', selected: _signUp, onTap: () => setState(() => _signUp = true)),
          ]),
          const SizedBox(height: 16),
          if (_signUp) ...[
            TextField(controller: _name, decoration: const InputDecoration(hintText: 'Full name')),
            const SizedBox(height: 10),
          ],
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Email')),
          const SizedBox(height: 10),
          TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(hintText: 'Password')),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: C.coral))),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _submit, child: Text(_signUp ? 'Create account' : 'Log in'))),
          const SizedBox(height: 6),
          const Center(child: Text('Demo only - any valid-looking email works.', style: TextStyle(color: C.muted, fontSize: 12))),
        ]),
      ),
    );
  }
}
