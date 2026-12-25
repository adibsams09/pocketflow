import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/allowance_period.dart';
import '../utils/date_utils.dart';

/// Allowance records in `allowance_periods`.
class AllowanceRepository {
  AllowanceRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'allowance_periods';

  /// The current allowance: the latest one already received.
  Future<AllowancePeriod?> fetchCurrent() async {
    final row = await _client
        .from(_table)
        .select()
        .lte('received_date', AppDates.toDb(AppDates.today()))
        .order('received_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : AllowancePeriod.fromMap(row);
  }

  /// Allowances received so far, newest first.
  Future<List<AllowancePeriod>> fetchHistory({int limit = 12}) async {
    final rows = await _client
        .from(_table)
        .select()
        .lte('received_date', AppDates.toDb(AppDates.today()))
        .order('received_date', ascending: false)
        .limit(limit);
    return rows.map(AllowancePeriod.fromMap).toList();
  }

  /// True if an allowance from [source] already starts on [receivedDate]
  /// (prevents creating the same renewal twice).
  Future<bool> existsOn(DateTime receivedDate, String source) async {
    final rows = await _client
        .from(_table)
        .select('id')
        .eq('received_date', AppDates.toDb(receivedDate))
        .eq('source', source)
        .limit(1);
    return rows.isNotEmpty;
  }

  Future<String> insert(AllowancePeriod period) async {
    final row = await _client.from(_table).insert(period.toMap()).select('id').single();
    return row['id'] as String;
  }

  Future<void> update(AllowancePeriod period) async {
    await _client.from(_table).update(period.toMap()).eq('id', period.id!);
  }

  /// Deletes one allowance in a single database transaction (migration
  /// 0005). With [deleteIncome] its linked income record is deleted too;
  /// expenses are never touched. Returns true when auto-renew was turned
  /// off on the remaining allowances (so the deleted one is not re-created).
  Future<bool> deletePeriod(String id, {required bool deleteIncome}) async {
    final result = await _client.rpc(
      'delete_allowance_period',
      params: {'p_allowance_id': id, 'p_delete_income': deleteIncome},
    );
    return result == true;
  }
}
