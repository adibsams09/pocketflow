import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';

/// In-app alerts in `notifications`.
class NotificationRepository {
  NotificationRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'notifications';

  Future<List<AppNotification>> fetchRecent({int limit = 50}) async {
    final rows = await _client
        .from(_table)
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(AppNotification.fromMap).toList();
  }

  /// Creates alerts; keys that already exist are skipped by the database.
  /// Returns only the alerts that were actually new.
  Future<List<AppNotification>> insertDrafts(List<NotificationDraft> drafts) async {
    if (drafts.isEmpty) return const [];
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    final rows = await _client
        .from(_table)
        .upsert(
          [for (final d in drafts) {...d.toMap(), 'user_id': userId}],
          onConflict: 'user_id,dedupe_key',
          ignoreDuplicates: true,
        )
        .select();
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<void> markRead(String id) async {
    await _client.from(_table).update({'is_read': true}).eq('id', id);
  }

  Future<void> markAllRead() async {
    await _client.from(_table).update({'is_read': true}).eq('is_read', false);
  }
}
