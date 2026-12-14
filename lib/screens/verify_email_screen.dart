import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_l10n.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/friza_button.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});
  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const _len = 6;
  static const _resendSeconds = 45;

  final _controllers = List.generate(_len, (_) => TextEditingController());
  final _nodes = List.generate(_len, (_) => FocusNode());
  Timer? _timer;
  int _seconds = _resendSeconds;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    for (final n in _nodes) {
      n.addListener(() => setState(() {})); // repaint active border
    }
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds--);
      }
    });
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _onChanged(int i, String v) {
    if (v.length > 2) {
      // pasted code: spread digits from this box onward
      final digits = v.replaceAll(RegExp(r'\D'), '');
      for (var k = 0; k < _len - i; k++) {
        _controllers[i + k].text = k < digits.length ? digits[k] : '';
      }
      final last = (i + digits.length).clamp(0, _len - 1);
      _nodes[last].requestFocus();
      setState(() {});
      return;
    }
    if (v.length == 2) {
      _controllers[i].text = v[1]; // overwrite typed digit
      _controllers[i].selection = const TextSelection.collapsed(offset: 1);
    }
    if (_controllers[i].text.isNotEmpty && i < _len - 1) {
      _nodes[i + 1].requestFocus();
    } else if (_controllers[i].text.isNotEmpty && i == _len - 1) {
      _nodes[i].unfocus();
    }
    setState(() {});
  }

  Future<void> _verify() async {
    if (_code.length < _len) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('enter_code'))));
      return;
    }
    setState(() => _loading = true);
    final err = await BackendService.instance
        .verifySignupOtp(widget.email, _code);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null && err != 'offline') {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    AppScope.of(context).restoreSession();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _resend() {
    unawaited(BackendService.instance.resendSignupOtp(widget.email));
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: context.tr('verify_title'),
      showSkip: false,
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
            child: const Icon(Icons.mark_email_unread_outlined,
                color: AppColors.forest, size: 22),
          ),
          const SizedBox(height: 18),
          AuthTitle(
            title: context.tr('check_inbox'),
            subtitle: context.tr('check_inbox_sub', {
              'email': widget.email.isEmpty ? context.tr('your_email') : widget.email,
            }),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              for (var i = 0; i < _len; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _otpBox(i)),
              ],
            ],
          ),
          const SizedBox(height: 22),
          FrizaButton(label: context.tr('verify_email'), onPressed: _verify, loading: _loading),
          const SizedBox(height: 16),
          Center(
            child: _seconds > 0
                ? Text(context.tr('resend_in', {'seconds': _seconds.toString().padLeft(2, '0')}),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ))
                : RedLink(context.tr('resend_code'), onPressed: _resend),
          ),
          const SizedBox(height: 10),
          Center(
            child: RedLink(context.tr('different_email'),
                onPressed: () => Navigator.maybePop(context)),
          ),
        ],
      ),
    );
  }

  Widget _otpBox(int i) {
    final focused = _nodes[i].hasFocus;
    return SizedBox(
      height: 52,
      child: Focus(
        onKeyEvent: (node, e) {
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.backspace &&
              _controllers[i].text.isEmpty &&
              i > 0) {
            _controllers[i - 1].clear();
            _nodes[i - 1].requestFocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: TextField(
          controller: _controllers[i],
          focusNode: _nodes[i],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          onChanged: (v) => _onChanged(i, v),
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            contentPadding: EdgeInsets.zero,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _controllers[i].text.isNotEmpty
                    ? AppColors.fieldBorder
                    : Colors.transparent,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: focused ? AppColors.forest : Colors.transparent, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}
