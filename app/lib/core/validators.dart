/// Reusable form validators. Each returns an error message or null if valid.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? required(String? v, {String field = 'This field'}) => (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? name(String? v) {
    if (v == null || v.trim().length < 2) return 'Enter at least 2 characters';
    if (v.trim().length > 80) return 'Keep it under 80 characters';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    if (!_email.hasMatch(v.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (v) => v != original() ? 'Passwords do not match' : null;

  static String? positiveNumber(String? v, {double max = 100000, String field = 'Value'}) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    final n = double.tryParse(v.trim());
    if (n == null) return 'Enter a number';
    if (n <= 0) return '$field must be greater than 0';
    if (n > max) return '$field is too large';
    return null;
  }

  static String? intInRange(String? v, int min, int max, {String field = 'Value'}) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Enter a whole number';
    if (n < min || n > max) return '$field must be between $min and $max';
    return null;
  }

  static String? url(String? v) {
    if (v == null || v.trim().isEmpty) return 'URL is required';
    final uri = Uri.tryParse(v.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return 'Enter a valid http(s) URL';
    }
    return null;
  }
}
