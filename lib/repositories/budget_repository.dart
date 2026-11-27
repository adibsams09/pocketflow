import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/monthly_budget.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';

/// Monthly budgets in `monthly_budgets`.
class BudgetRepository {
  BudgetRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'monthly_budgets';

  Future<List<MonthlyBudget>> fetchForMonth(DateTime month) async {
    final rows = await _client
        .from(_table)
        .select(MonthlyBudget.selectColumns)
        .eq('month', AppDates.toDb(AppDates.firstOfMonth(month)));
    return rows.map(MonthlyBudget.fromMap).toList();
  }

  Future<void> insert({required DateTime month, String? categoryId, required int limitCents}) async {
    await _client.from(_table).insert({
      'month': AppDates.toDb(AppDates.firstOfMonth(month)),
      'category_id': categoryId,
      'limit_amount': Money.toDb(limitCents),
    });
  }

  Future<void> updateLimit(String id, int limitCents) async {
    await _client.from(_table).update({'limit_amount': Money.toDb(limitCents)}).eq('id', id);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
