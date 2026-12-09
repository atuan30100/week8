abstract final class Validators {
  static String? email(String? value) {
    if (value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }
  static String? password(String? value) => value == null || value.length < 6 ? 'Use at least 6 characters' : null;
}
