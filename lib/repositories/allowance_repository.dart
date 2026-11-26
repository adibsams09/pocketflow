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

  Future<String> insert(AllowancePeriod period) async {
    final row = await _client.from(_table).insert(period.toMap()).select('id').single();
    return row['id'] as String;
  }

  Future<void> update(AllowancePeriod period) async {
    await _client.from(_table).update(period.toMap()).eq('id', period.id!);
  }
}
