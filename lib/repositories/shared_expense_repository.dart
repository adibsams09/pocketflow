import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/shared_expense.dart';
import '../utils/money.dart';

/// Saved Shared Expense Calculator results in `shared_expenses`.
class SharedExpenseRepository {
  SharedExpenseRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'shared_expenses';

  Future<List<SharedExpense>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select(SharedExpense.selectColumns)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(SharedExpense.fromMap).toList();
  }

  Future<String> insert({
    required String description,
    required String expenseType,
    required int totalCents,
    required int participants,
    required int shareCents,
  }) async {
    final row = await _client
        .from(_table)
        .insert({
          'description': description.trim(),
          'expense_type': expenseType,
          'total_amount': Money.toDb(totalCents),
          'participants': participants,
          'share_amount': Money.toDb(shareCents),
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
