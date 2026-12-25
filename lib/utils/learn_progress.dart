import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';

/// True when a quiz score counts as passing (≥ [quizPassMark]).
bool isQuizPassed(int score, int total) => total > 0 && score / total >= quizPassMark;

/// Best result per topic, from all saved attempts.
class TopicProgress {
  final int bestScore;
  final int total;
  final int attempts;
  const TopicProgress({required this.bestScore, required this.total, required this.attempts});

  bool get passed => isQuizPassed(bestScore, total);
}

Map<String, TopicProgress> topicProgress(Iterable<QuizResult> results) {
  final map = <String, TopicProgress>{};
  for (final r in results) {
    final current = map[r.quizKey];
    if (current == null) {
      map[r.quizKey] = TopicProgress(bestScore: r.score, total: r.total, attempts: 1);
      continue;
    }
    // Compare as fractions in case a quiz changed length between attempts.
    final better = r.score * current.total > current.bestScore * r.total;
    map[r.quizKey] = TopicProgress(
      bestScore: better ? r.score : current.bestScore,
      total: better ? r.total : current.total,
      attempts: current.attempts + 1,
    );
  }
  return map;
}

/// Keys of topics whose best score is a pass (only topics that still exist).
Set<String> completedTopicKeys(Map<String, TopicProgress> progress, Iterable<String> topicKeys) {
  return {
    for (final k in topicKeys)
      if (progress[k]?.passed ?? false) k,
  };
}

class LearnRecommendation {
  final String topicKey;
  final String reason;
  const LearnRecommendation(this.topicKey, this.reason);
}

/// Picks one topic to suggest on Home, based on the student's own data.
/// Topics already completed are never suggested. Returns null when every
/// topic in [order] is completed.
LearnRecommendation? recommendTopic({
  required Set<String> completedKeys,
  required bool survivalActive,
  required double foodSharePercent,
  required bool hasBudgets,
  required bool hasSavingsGoals,
  required bool receivesPtptn,
  List<String>? order,
}) {
  final keys = order ?? [for (final t in learnTopics) t.key];
  bool open(String key) => keys.contains(key) && !completedKeys.contains(key);

  if (survivalActive && open('emergency_fund')) {
    return LearnRecommendation('emergency_fund', S.current.lrEmergency);
  }
  if (receivesPtptn && open('ptptn_smart')) {
    return LearnRecommendation('ptptn_smart', S.current.lrPtptn);
  }
  if (foodSharePercent >= 40 && open('campus_saving')) {
    return LearnRecommendation(
      'campus_saving',
      S.current.lrFood(foodSharePercent.round()),
    );
  }
  if (!hasBudgets && open('budget_basics')) {
    return LearnRecommendation('budget_basics', S.current.lrBudget);
  }
  if (!hasSavingsGoals && open('saving_goals')) {
    return LearnRecommendation('saving_goals', S.current.lrSavings);
  }
  for (final k in keys) {
    if (!completedKeys.contains(k)) return LearnRecommendation(k, S.current.lrNext);
  }
  return null;
}
