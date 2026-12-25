import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/transaction_category.dart';

/// Reads system categories and the student's own categories.
class CategoryRepository {
  CategoryRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<TransactionCategory>> fetchAll() async {
    final rows = await _client
        .from('categories')
        .select()
        .order('type', ascending: true)
        .order('sort_order', ascending: true);
    return rows.map(TransactionCategory.fromMap).toList();
  }

  /// Creates a category owned by the signed-in student.
  Future<TransactionCategory> createCustom({
    required String name,
    required String type,
    required String icon,
    required bool isEssential,
  }) async {
    final userId = _client.auth.currentUser!.id;
    final row = await _client
        .from('categories')
        .insert({
          'user_id': userId,
          'type': type,
          'name': name.trim(),
          'icon': icon,
          'is_essential': isEssential,
          'sort_order': 100,
        })
        .select()
        .single();
    return TransactionCategory.fromMap(row);
  }

  /// Deletes one of the student's own categories. Returns false (and
  /// deletes nothing) when transactions or recurring records still use it;
  /// the database blocks that delete. Budgets for the category are removed
  /// with it.
  Future<bool> deleteCustom(String id) async {
    try {
      await _client.from('categories').delete().eq('id', id).eq('user_id', _client.auth.currentUser!.id);
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23503') return false; // foreign key: still in use
      rethrow;
    }
  }
}
