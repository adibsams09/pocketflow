import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/utils/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('Database error messages', () {
    test('a missing column asks for the latest migration', () {
      const e = PostgrestException(message: 'column monthly_budgets.is_auto does not exist', code: '42703');
      expect(isMissingSchemaError(e), isTrue);
      expect(friendlyErrorMessage(e), contains('latest migration'));
    });

    test('a missing function (schema cache) also asks for the migration', () {
      const e = PostgrestException(message: 'Could not find the function public.reset_my_data', code: 'PGRST202');
      expect(isMissingSchemaError(e), isTrue);
    });

    test('permission errors are explained', () {
      const e = PostgrestException(message: 'permission denied for table profiles', code: '42501');
      expect(isMissingSchemaError(e), isFalse);
      expect(friendlyErrorMessage(e), 'You do not have permission to do this.');
    });

    test('other database errors use the general message', () {
      const e = PostgrestException(message: 'duplicate key value', code: '23505');
      expect(friendlyErrorMessage(e), 'We could not load or save your data. Please try again.');
    });
  });
}
