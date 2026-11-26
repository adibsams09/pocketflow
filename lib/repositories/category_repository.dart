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
}
