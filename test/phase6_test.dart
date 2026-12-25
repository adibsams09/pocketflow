import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/screens/privacy_security_screen.dart';

void main() {
  group('Delete account confirmation word', () {
    test('accepts DELETE, ignoring surrounding spaces', () {
      expect(isDeleteConfirmed('DELETE'), isTrue);
      expect(isDeleteConfirmed(' DELETE  '), isTrue);
    });

    test('rejects anything else', () {
      expect(isDeleteConfirmed(''), isFalse);
      expect(isDeleteConfirmed('delete'), isFalse);
      expect(isDeleteConfirmed('DELET'), isFalse);
      expect(isDeleteConfirmed('RESET'), isFalse);
    });
  });
}
