/// Form validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static final _username = RegExp(r'^[a-z0-9_]+$');
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static const usernameMin = 3;
  static const usernameMax = 20;
  static const displayNameMax = 40;
  static const passwordMin = 8;

  /// Lowercase letters, numbers and underscore; 3–20 characters.
  static String? username(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Choose a username';
    if (v.length < usernameMin) return 'At least $usernameMin characters';
    if (v.length > usernameMax) return 'At most $usernameMax characters';
    if (!_username.hasMatch(v)) return 'Use lowercase letters, numbers and _ only';
    return null;
  }

  static String? displayName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Add your name';
    if (v.length > displayNameMax) return 'At most $displayNameMax characters';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(v)) return 'That email doesn\'t look right';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password';
    if (v.length < passwordMin) return 'At least $passwordMin characters';
    return null;
  }
}
