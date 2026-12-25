import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/learn_topic.dart';

/// Quiz attempts (table `quiz_results`, created in migration 0001).
/// Row Level Security limits every query to the signed-in student.
class QuizRepository {
  QuizRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<QuizResult>> fetchAll() async {
    final rows = await _client
        .from('quiz_results')
        .select('quiz_key, score, total, completed_at')
        .order('completed_at', ascending: false)
        .limit(500);
    return rows.map(QuizResult.fromMap).toList();
  }

  Future<void> insert({required String quizKey, required int score, required int total}) async {
    await _client.from('quiz_results').insert({'quiz_key': quizKey, 'score': score, 'total': total});
  }
}
