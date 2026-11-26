import 'money.dart';

/// Form validation rules shared by the auth and profile screens.
///
/// Each method returns an error message (shown under the field) or
/// `null` when the value is valid.
class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _hasLetter = RegExp(r'[A-Za-z]');
  static final RegExp _hasDigit = RegExp(r'\d');
  static final RegExp _code = RegExp(r'^\d{6,8}$');

  static const int passwordMinLength = 8;

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email address.';
    if (v.length > 254 || !_email.hasMatch(v)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Login only checks that something was typed; the server decides
  /// whether it is correct.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password.';
    return null;
  }

  /// Rules for creating a new password.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please create a password.';
    if (v.length < passwordMinLength) {
      return 'Password must be at least $passwordMinLength characters.';
    }
    if (!_hasLetter.hasMatch(v) || !_hasDigit.hasMatch(v)) {
      return 'Password must contain both letters and numbers.';
    }
    return null;
  }

  /// Returns a validator that compares against the current password text.
  static String? Function(String?) confirmPassword(String Function() original) {
    return (String? value) {
      if (value == null || value.isEmpty) return 'Please confirm your password.';
      if (value != original()) return 'Passwords do not match.';
      return null;
    };
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your full name.';
    if (v.length < 2) return 'Name is too short.';
    if (v.length > 100) return 'Name must be 100 characters or fewer.';
    if (_hasDigit.hasMatch(v)) return 'Name should not contain numbers.';
    return null;
  }

  static String? university(String? value) =>
      _requiredText(value, 'your university', max: 150);

  static String? programme(String? value) =>
      _requiredText(value, 'your programme of study', max: 150);

  /// Money amount typed in a form. Use [required] = false for optional
  /// fields (empty means RM 0). Zero is only accepted when optional.
  static String? amount(String? value, {bool required = true}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return required ? 'Please enter an amount.' : null;
    final cents = Money.parseInput(v);
    if (cents == null) return 'Enter a valid amount, e.g. 12.50';
    if (required && cents == 0) return 'Amount must be more than RM 0.';
    if (cents > Money.maxInputCents) return 'Amount is too large.';
    return null;
  }

  static String? requiredField(String? value, String what, {int max = 100}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter $what.';
    if (v.length > max) return 'Must be $max characters or fewer.';
    return null;
  }

  static String? resetCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter the code from your email.';
    if (!_code.hasMatch(v)) return 'The code should be 6 to 8 digits.';
    return null;
  }

  static String? _requiredText(String? value, String what, {int min = 2, int max = 150}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter $what.';
    if (v.length < min) return 'Please enter at least $min characters.';
    if (v.length > max) return 'Must be $max characters or fewer.';
    return null;
  }
}
