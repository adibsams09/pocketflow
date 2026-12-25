import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/transaction_category.dart';
import 'package:mybudget_flutter/screens/reset_data_dialog.dart';

void main() {
  group('Reset confirmation word', () {
    test('accepts RESET, ignoring surrounding spaces', () {
      expect(isResetConfirmed('RESET'), isTrue);
      expect(isResetConfirmed('  RESET '), isTrue);
    });

    test('rejects anything else', () {
      expect(isResetConfirmed(''), isFalse);
      expect(isResetConfirmed('reset'), isFalse);
      expect(isResetConfirmed('RESE'), isFalse);
      expect(isResetConfirmed('RESET ALL'), isFalse);
    });
  });

  group('Custom categories', () {
    TransactionCategory category({String? userId}) => TransactionCategory.fromMap({
          'id': 'c1',
          'user_id': userId,
          'type': 'expense',
          'key': userId == null ? 'campus_food' : null,
          'name': userId == null ? 'Campus Food' : 'Gym',
          'icon': 'restaurant',
          'is_essential': false,
          'sort_order': 1,
        });

    test('system categories are not custom', () {
      expect(category().isCustom, isFalse);
    });

    test('a category with an owner is custom', () {
      expect(category(userId: 'u1').isCustom, isTrue);
    });
  });
}
