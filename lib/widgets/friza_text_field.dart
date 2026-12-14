import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../theme/app_theme.dart';

class FrizaTextField extends StatefulWidget {
  const FrizaTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final Iterable<String>? autofillHints;

  @override
  State<FrizaTextField> createState() => _FrizaTextFieldState();
}

class _FrizaTextFieldState extends State<FrizaTextField> {
  bool _obscure = true;

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _obscure,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator == null
              ? null
              : (value) {
                  final key = widget.validator!(value);
                  return key == null ? null : context.tr(key);
                },
          autofillHints: widget.autofillHints,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            suffixIcon: widget.isPassword
                ? IconButton(
                    splashRadius: 18,
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  )
                : null,
            enabledBorder: _border(Theme.of(context).colorScheme.outline),
            focusedBorder: _border(Theme.of(context).colorScheme.primary, 1.4),
            errorBorder: _border(AppColors.red),
            focusedErrorBorder: _border(Theme.of(context).colorScheme.error, 1.4),
            errorStyle: const TextStyle(fontSize: 10.5, color: AppColors.red),
          ),
        ),
      ],
    );
  }
}
