import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/locale_cubit.dart';
import '../l10n/app_l10n.dart';
import '../theme/app_theme.dart';

/// Four-language selector used by the legacy auth scaffold.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, this.onChanged});
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LocaleCubit>();
    final code = cubit.state.languageCode;
    return PopupMenuButton<String>(
      onSelected: (c) {
        cubit.set(c);
        onChanged?.call(c);
      },
      itemBuilder: (_) => [
        for (final c in LocaleCubit.supported)
          PopupMenuItem(value: c, child: Text(context.tr('lang_$c'))),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.tr('lang_$code'),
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
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            )),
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
            style: TextStyle(
              fontSize: 10.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SocialButton(context.tr('google'), onGoogle)),
            const SizedBox(width: 12),
            Expanded(child: _SocialButton(context.tr('apple'), onApple)),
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
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: Theme.of(context).colorScheme.outline),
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
                child: RedLink(context.tr('skip'),
                    size: 12,
                    onPressed: () => Navigator.of(context)
                        .popUntil((route) => route.isFirst)),
              ),
          ],
        ),
      ),
    );
  }
}
