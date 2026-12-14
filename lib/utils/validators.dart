/// Returns a translation key, or null when the value is valid.
class Validators {
  static String? required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'field_required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'email_required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'err_valid_email';
  }

  /// 8+ characters, at least one letter and one number.
  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'password_required';
    if (v.length < 8) return 'password_short';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'password_letter';
    }
    return null;
  }

  static String? loginPassword(String? v) =>
      (v == null || v.isEmpty) ? 'password_required' : null;
}
