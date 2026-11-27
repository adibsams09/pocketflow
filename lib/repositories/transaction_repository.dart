import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/transaction_record.dart';
import '../utils/date_utils.dart';

/// Income and expense records in `transactions`.
class TransactionRepository {
  TransactionRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'transactions';

  /// Transactions dated from [from] to [to] (both included), newest first.
  Future<List<TransactionRecord>> fetchBetween(DateTime from, DateTime to) async {
    final rows = await _client
        .from(_table)
        .select(TransactionRecord.selectColumns)
        .gte('transaction_date', AppDates.toDb(from))
        .lte('transaction_date', AppDates.toDb(to))
        .order('transaction_date', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(TransactionRecord.fromMap).toList();
  }

  /// The most recent transactions (any date up to today).
  Future<List<TransactionRecord>> fetchRecent({int limit = 5}) async {
    final rows = await _client
        .from(_table)
        .select(TransactionRecord.selectColumns)
        .lte('transaction_date', AppDates.toDb(AppDates.today()))
        .order('transaction_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(TransactionRecord.fromMap).toList();
  }

  /// Inserts a transaction and returns its new id.
  Future<String> insert(Map<String, dynamic> data) async {
    final row = await _client.from(_table).insert(data).select('id').single();
    return row['id'] as String;
  }

  /// Records occurrences of recurring items. Dates already recorded for
  /// the same item are skipped by the database (unique rule), so this is
  /// safe to call again.
  Future<void> insertRecurringOccurrences(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _client.from(_table).upsert(
          [for (final r in rows) {...r, 'user_id': userId}],
          onConflict: 'recurring_id,transaction_date',
          ignoreDuplicates: true,
        );
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    await _client.from(_table).update(data).eq('id', id);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
