import 'package:flutter/widgets.dart';

/// One part of an article: optional heading, paragraphs, then bullets.
class LearnSection {
  final String? heading;
  final List<String> paragraphs;
  final List<String> bullets;
  const LearnSection({this.heading, this.paragraphs = const [], this.bullets = const []});
}

/// A reference shown at the end of an article.
class LearnSource {
  final String name;
  final String url;
  const LearnSource(this.name, this.url);
}

/// A multiple-choice question; [answer] is the index of the correct option.
class QuizQuestion {
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
  });
}

/// A group of topics shown together on the Learn screen.
class LearnGroup {
  final String key;
  final String title;
  const LearnGroup(this.key, this.title);
}

/// A financial literacy topic: a short article and its quiz.
/// The content is stored in the app (works offline); only quiz scores are
/// saved in Supabase (`quiz_results`, keyed by [key]).
class LearnTopic {
  final String key;
  final String groupKey;
  final String title;
  final String summary;
  final int minutes;
  final IconData icon;
  final List<LearnSection> sections;
  final List<String> keyPoints;
  final List<LearnSource> sources;
  final List<QuizQuestion> quiz;

  const LearnTopic({
    required this.key,
    required this.groupKey,
    required this.title,
    required this.summary,
    required this.minutes,
    required this.icon,
    required this.sections,
    required this.keyPoints,
    required this.sources,
    required this.quiz,
  });
}

/// One saved quiz attempt (table `quiz_results`).
class QuizResult {
  final String quizKey;
  final int score;
  final int total;
  final DateTime completedAt;

  const QuizResult({
    required this.quizKey,
    required this.score,
    required this.total,
    required this.completedAt,
  });

  factory QuizResult.fromMap(Map<String, dynamic> map) {
    return QuizResult(
      quizKey: map['quiz_key'] as String,
      score: (map['score'] as num).toInt(),
      total: (map['total'] as num).toInt(),
      completedAt: DateTime.parse(map['completed_at'] as String).toLocal(),
    );
  }
}
