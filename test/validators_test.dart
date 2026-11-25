import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('   '), isNotNull);
      expect(Validators.email('ali'), isNotNull);
      expect(Validators.email('ali@upsi'), isNotNull);
      expect(Validators.email('ali @siswa.upsi.edu.my'), isNotNull);
    });

    test('accepts valid student emails (with surrounding spaces)', () {
      expect(Validators.email('ali@siswa.upsi.edu.my'), isNull);
      expect(Validators.email('  nur.aisyah@student.um.edu.my  '), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('requires 8+ characters with letters and numbers', () {
      expect(Validators.newPassword(''), isNotNull);
      expect(Validators.newPassword('abc123'), isNotNull); // too short
      expect(Validators.newPassword('abcdefgh'), isNotNull); // no digit
      expect(Validators.newPassword('12345678'), isNotNull); // no letter
      expect(Validators.newPassword('budget2026'), isNull);
    });
  });

  test('confirmPassword compares with the original', () {
    var original = 'budget2026';
    final validate = Validators.confirmPassword(() => original);
    expect(validate(''), isNotNull);
    expect(validate('budget2025'), isNotNull);
    expect(validate('budget2026'), isNull);
    original = 'changed123';
    expect(validate('budget2026'), isNotNull);
  });

  group('Validators.fullName', () {
    test('validates length and digits', () {
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('Ali 123'), isNotNull);
      expect(Validators.fullName('A' * 101), isNotNull);
      expect(Validators.fullName("Nur Aisyah binti Ahmad"), isNull);
      expect(Validators.fullName("Muthu a/l Ramasamy"), isNull);
    });
  });

  test('university and programme are required', () {
    expect(Validators.university(''), isNotNull);
    expect(Validators.university('Universiti Pendidikan Sultan Idris (UPSI)'), isNull);
    expect(Validators.programme(' '), isNotNull);
    expect(Validators.programme('Bachelor of Education (IT)'), isNull);
  });

  test('reset code must be 6 to 8 digits', () {
    expect(Validators.resetCode(''), isNotNull);
    expect(Validators.resetCode('12345'), isNotNull);
    expect(Validators.resetCode('12a456'), isNotNull);
    expect(Validators.resetCode('123456'), isNull);
    expect(Validators.resetCode('12345678'), isNull);
    expect(Validators.resetCode('123456789'), isNotNull);
  });
}
