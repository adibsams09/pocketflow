import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/savings_goal.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';

/// Savings goals and their contributions.
class SavingsRepository {
  SavingsRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<SavingsGoal>> fetchGoals() async {
    final rows = await _client
        .from('savings_goals')
        .select(SavingsGoal.selectColumns)
        .order('created_at', ascending: true);
    return rows.map(SavingsGoal.fromMap).toList();
  }

  Future<void> createGoal({
    required String name,
    String? templateKey,
    required int targetCents,
    DateTime? targetDate,
  }) async {
    await _client.from('savings_goals').insert({
      'name': name.trim(),
      'template_key': templateKey,
      'target_amount': Money.toDb(targetCents),
      'target_date': targetDate == null ? null : AppDates.toDb(targetDate),
    });
  }

  Future<void> addContribution({
    required String goalId,
    required int amountCents,
    required DateTime date,
    String? note,
  }) async {
    final trimmed = note?.trim();
    await _client.from('savings_contributions').insert({
      'goal_id': goalId,
      'amount': Money.toDb(amountCents),
      'contribution_date': AppDates.toDb(date),
      'note': (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    });
  }

  Future<void> setCompleted(String goalId, bool completed) async {
    await _client.from('savings_goals').update({'is_completed': completed}).eq('id', goalId);
  }
}
