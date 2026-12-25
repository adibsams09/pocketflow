import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/semester_plan.dart';

/// Semester plans in `semester_plans`. Only one plan is active at a time.
class SemesterPlanRepository {
  SemesterPlanRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'semester_plans';

  Future<SemesterPlan?> fetchActive() async {
    final row = await _client.from(_table).select().eq('is_active', true).maybeSingle();
    return row == null ? null : SemesterPlan.fromMap(row);
  }

  /// Creates a new active plan. Any previous active plan is kept as
  /// history but marked inactive first (the database allows one active).
  Future<void> createActive(SemesterPlan plan) async {
    await _client.from(_table).update({'is_active': false}).eq('is_active', true);
    await _client.from(_table).insert(plan.toMap());
  }

  Future<void> update(SemesterPlan plan) async {
    await _client.from(_table).update(plan.toMap()).eq('id', plan.id!);
  }

  /// Deletes a plan. Allowances linked to it are kept (the link is cleared
  /// by the database); transactions are not affected.
  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
