import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/utils/money.dart';

void main() {
  test('toCents reads numbers and text from the database', () {
    expect(Money.toCents(12), 1200);
    expect(Money.toCents(12.5), 1250);
    expect(Money.toCents(0.1 + 0.2), 30); // no float error after rounding
    expect(Money.toCents('1800.00'), 180000);
    expect(Money.toCents(null), 0);
  });

  test('parseInput accepts valid amounts only', () {
    expect(Money.parseInput('12'), 1200);
    expect(Money.parseInput('12.5'), 1250);
    expect(Money.parseInput('12.05'), 1205);
    expect(Money.parseInput(' 1,200.50 '), 120050);
    expect(Money.parseInput(''), isNull);
    expect(Money.parseInput('-5'), isNull);
    expect(Money.parseInput('12.345'), isNull);
    expect(Money.parseInput('abc'), isNull);
  });

  test('format shows RM with thousands separators', () {
    expect(Money.format(0), 'RM 0.00');
    expect(Money.format(1250), 'RM 12.50');
    expect(Money.format(123450), 'RM 1,234.50');
    expect(Money.format(123456789), 'RM 1,234,567.89');
    expect(Money.format(-500), '-RM 5.00');
    expect(Money.format(180000, withDecimals: false), 'RM 1,800');
  });

  test('divide rounds down and never divides by zero', () {
    expect(Money.divide(180000, 120), 1500);
    expect(Money.divide(1000, 3), 333);
    expect(Money.divide(1000, 0), 0);
  });

  test('toInputText', () {
    expect(Money.toInputText(1250), '12.50');
    expect(Money.toInputText(0), '');
  });
}
