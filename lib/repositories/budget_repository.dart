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

  Future<void> insert({
    required DateTime month,
    String? categoryId,
    required int limitCents,
    bool isAuto = false,
  }) async {
    await _client.from(_table).insert({
      'month': AppDates.toDb(AppDates.firstOfMonth(month)),
      'category_id': categoryId,
      'limit_amount': Money.toDb(limitCents),
      'is_auto': isAuto,
    });
  }

  /// Inserts an automatic budget; returns false if one already exists for
  /// that month and category (e.g. two reloads ran at the same time).
  Future<bool> insertAuto({required DateTime month, String? categoryId, required int limitCents}) async {
    try {
      await insert(month: month, categoryId: categoryId, limitCents: limitCents, isAuto: true);
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') return false; // unique index: already there
      rethrow;
    }
  }

  /// Changes a limit. [isAuto] false marks a budget the student edited.
  Future<void> updateLimit(String id, int limitCents, {bool? isAuto}) async {
    await _client.from(_table).update({
      'limit_amount': Money.toDb(limitCents),
      if (isAuto != null) 'is_auto': isAuto,
    }).eq('id', id);
  }

  Future<void> setAuto(String id, bool isAuto) async {
    await _client.from(_table).update({'is_auto': isAuto}).eq('id', id);
  }

  /// Marks every budget of [month] as automatic (RLS: own rows only).
  Future<void> markMonthAuto(DateTime month) async {
    await _client
        .from(_table)
        .update({'is_auto': true}).eq('month', AppDates.toDb(AppDates.firstOfMonth(month)));
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
