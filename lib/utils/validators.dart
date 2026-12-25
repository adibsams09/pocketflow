import '../l10n/app_strings.dart';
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
    if (v.isEmpty) return S.current.vEnterEmail;
    if (v.length > 254 || !_email.hasMatch(v)) {
      return S.current.vValidEmail;
    }
    return null;
  }

  /// Login only checks that something was typed; the server decides
  /// whether it is correct.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return S.current.vEnterPassword;
    return null;
  }

  /// Rules for creating a new password.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return S.current.vCreatePassword;
    if (v.length < passwordMinLength) {
      return S.current.vPasswordMin(passwordMinLength);
    }
    if (!_hasLetter.hasMatch(v) || !_hasDigit.hasMatch(v)) {
      return S.current.vPasswordMix;
    }
    return null;
  }

  /// Returns a validator that compares against the current password text.
  static String? Function(String?) confirmPassword(String Function() original) {
    return (String? value) {
      if (value == null || value.isEmpty) return S.current.vConfirmPassword;
      if (value != original()) return S.current.vPasswordsDiffer;
      return null;
    };
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return S.current.vEnterFullName;
    if (v.length < 2) return S.current.vNameShort;
    if (v.length > 100) return S.current.vNameLong;
    if (_hasDigit.hasMatch(v)) return S.current.vNameDigits;
    return null;
  }

  static String? university(String? value) =>
      _requiredText(value, 'your university', max: 150);

  static String? programme(String? value) =>
      _requiredText(value, 'your programme of study', max: 150);

  /// Money amount typed in a form. Use [required] = false for optional
  /// fields (empty means RM 0). Zero is only accepted when optional.
  /// [allowZero]: the field must be filled in, but RM 0 is accepted
  /// (e.g. "Tuition fees: enter 0 if none").
  static String? amount(String? value, {bool required = true, bool allowZero = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return required ? S.current.vEnterAmount : null;
    final cents = Money.parseInput(v);
    if (cents == null) return S.current.vValidAmount;
    if (required && !allowZero && cents == 0) return S.current.vAmountZero;
    if (cents > Money.maxInputCents) return S.current.amountTooLarge;
    return null;
  }

  static String? requiredField(String? value, String what, {int max = 100}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return S.current.vPleaseEnter(what);
    if (v.length > max) return S.current.vMaxChars(max);
    return null;
  }

  static String? resetCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return S.current.vEnterCode;
    if (!_code.hasMatch(v)) return S.current.vCodeDigits;
    return null;
  }

  static String? _requiredText(String? value, String what, {int min = 2, int max = 150}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return S.current.vPleaseEnter(what);
    if (v.length < min) return S.current.vMinChars(min);
    if (v.length > max) return S.current.vMaxChars(max);
    return null;
  }
}
