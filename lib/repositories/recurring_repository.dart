import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/recurring_transaction.dart';
import '../utils/date_utils.dart';

/// Recurring items in `recurring_transactions`.
class RecurringRepository {
  RecurringRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'recurring_transactions';

  Future<List<RecurringTransaction>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select(RecurringTransaction.selectColumns)
        .order('is_active', ascending: false)
        .order('next_due_date', ascending: true);
    return rows.map(RecurringTransaction.fromMap).toList();
  }

  /// Active items whose next date is today or earlier.
  Future<List<RecurringTransaction>> fetchDue(DateTime today) async {
    final rows = await _client
        .from(_table)
        .select(RecurringTransaction.selectColumns)
        .eq('is_active', true)
        .lte('next_due_date', AppDates.toDb(today));
    return rows.map(RecurringTransaction.fromMap).toList();
  }

  Future<String> insert(RecurringTransaction item) async {
    final row = await _client.from(_table).insert(item.toMap()).select('id').single();
    return row['id'] as String;
  }

  Future<void> update(RecurringTransaction item) async {
    await _client.from(_table).update(item.toMap()).eq('id', item.id!);
  }

  Future<void> setNextDueDate(String id, DateTime next) async {
    await _client.from(_table).update({'next_due_date': AppDates.toDb(next)}).eq('id', id);
  }

  Future<void> setActive(String id, bool active) async {
    await _client.from(_table).update({'is_active': active}).eq('id', id);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
