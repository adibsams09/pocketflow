/// Money helpers.
///
/// All calculations in the app use whole **sen** (int) so there are no
/// floating-point rounding errors (RM 12.50 is stored as 1250).
/// The database stores RM as numeric(12,2).
class Money {
  Money._();

  /// Largest amount accepted from a form: RM 1,000,000.00
  static const int maxInputCents = 100000000;

  static final RegExp _inputPattern = RegExp(r'^\d+(\.\d{1,2})?$');

  /// Converts a database value (number or text) to sen.
  static int toCents(Object? value) {
    if (value == null) return 0;
    if (value is int) return value * 100;
    if (value is num) return (value * 100).round();
    if (value is String) {
      final parsed = double.tryParse(value);
      return parsed == null ? 0 : (parsed * 100).round();
    }
    return 0;
  }

  /// Converts sen to the value sent to the database.
  static double toDb(int cents) => cents / 100;

  /// Parses text typed by the user ("12", "12.5", "1,200.50").
  /// Returns null if it is not a valid non-negative amount with at most
  /// two decimal places.
  static int? parseInput(String text) {
    final cleaned = text.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty || !_inputPattern.hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final ringgit = int.parse(parts[0]);
    var sen = 0;
    if (parts.length == 2) {
      sen = int.parse(parts[1].padRight(2, '0'));
    }
    return ringgit * 100 + sen;
  }

  /// Plain text for a form field, e.g. 1250 -> "12.50".
  static String toInputText(int cents) {
    if (cents <= 0) return '';
    return (cents / 100).toStringAsFixed(2);
  }

  /// Display format, e.g. 123450 -> "RM 1,234.50", -500 -> "-RM 5.00".
  static String format(int cents, {bool withDecimals = true}) {
    final negative = cents < 0;
    final abs = cents.abs();
    final ringgit = abs ~/ 100;
    final sen = abs % 100;

    final digits = ringgit.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write(',');
    }

    final decimals = withDecimals ? '.${sen.toString().padLeft(2, '0')}' : '';
    return '${negative ? '-' : ''}RM $buffer$decimals';
  }

  /// Divides sen evenly, rounding down to whole sen (never overspends).
  static int divide(int cents, int parts) {
    if (parts <= 0) return 0;
    return cents ~/ parts;
  }
}
