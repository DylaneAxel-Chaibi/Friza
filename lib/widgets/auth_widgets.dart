import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../theme/app_theme.dart';

/// "English v" dropdown.
class LanguageSelector extends StatefulWidget {
  const LanguageSelector({super.key, this.onChanged});
  final ValueChanged<String>? onChanged;

  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector> {
  static const _langs = {'en': 'English', 'fr': 'Français', 'ar': 'العربية'};
  String _code = 'en';

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (c) {
        setState(() => _code = c);
        widget.onChanged?.call(c);
      },
      itemBuilder: (_) => [
        for (final e in _langs.entries)
          PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_langs[_code]!,
              style: const TextStyle(
                  color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w700)),
          const Icon(Icons.keyboard_arrow_down, color: AppColors.red, size: 18),
        ],
      ),
    );
  }
}

/// Big bold heading + muted subtitle.
class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.6)),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted, height: 1.4)),
        ],
      ],
    );
  }
}

/// Small red bold text button ("Skip", "Forgot password?", ...).
class RedLink extends StatelessWidget {
  const RedLink(this.label, {super.key, required this.onPressed, this.size = 11});
  final String label;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.red,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700)),
    );
  }
}

/// "or continue with" + Google / Apple buttons.
class SocialAuthRow extends StatelessWidget {
  const SocialAuthRow({super.key, required this.dividerText, this.onGoogle, this.onApple});
  final String dividerText;
  final VoidCallback? onGoogle;
  final VoidCallback? onApple;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(dividerText,
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SocialButton('Google', onGoogle)),
            const SizedBox(width: 12),
            Expanded(child: _SocialButton('Apple', onApple)),
          ],
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton(this.label, this.onPressed);
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        onPressed: onPressed ?? () {},
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.fieldBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Shared page shell: top bar (back + language OR title), scrollable body,
/// optional "Skip" pinned to the bottom.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.title,
    this.showBack = true,
    this.showLanguage = true,
    this.showSkip = true,
  });

  final Widget child;
  final String? title; // when set, replaces the language selector
  final bool showBack;
  final bool showLanguage;
  final bool showSkip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, size: 20),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                  if (title != null)
                    Text(title!,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))
                  else if (showLanguage)
                    const LanguageSelector(),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: child,
              ),
            ),
            if (showSkip)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: RedLink('Skip',
                    size: 12,
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context, AppRoutes.home, (_) => false)),
              ),
          ],
        ),
      ),
    );
  }
}
