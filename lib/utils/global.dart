/// Form validators shared by every screen.
abstract final class Validators {
  static String? required(String? value, [String field = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    return isValid ? null : 'Enter a valid email';
  }

  /// Digits with an optional leading +, spaces or dashes; 10 to 15 digits.
  static String? phone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Phone number is required';
    final digits = phone.replaceAll(RegExp(r'[\s-]'), '');
    final isValid = RegExp(r'^\+?\d{10,15}$').hasMatch(digits);
    return isValid ? null : 'Enter a valid phone number, e.g. +92 300 1234567';
  }

  /// Optional link. Empty is fine; otherwise it must look like a web address.
  static String? optionalUrl(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    final isValid = RegExp(r'^(https?://)?[\w-]+(\.[\w-]+)+(/\S*)?$').hasMatch(url);
    return isValid ? null : 'Enter a valid link';
  }

  /// Optional LinkedIn link: empty, or a linkedin.com address.
  static String? linkedin(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    if (optionalUrl(url) != null || !url.toLowerCase().contains('linkedin.com/')) {
      return 'Enter your LinkedIn link, e.g. linkedin.com/in/your-name';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Use at least 8 characters';
    return null;
  }
}
