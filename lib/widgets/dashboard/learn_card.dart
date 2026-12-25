import 'package:flutter/material.dart';

import '../../content/learn_content.dart';
import '../../l10n/app_strings.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/learn_progress.dart';
import '../design_a.dart';

/// Topic suggested for this student, from their dashboard data.
LearnRecommendation? learnRecommendationFor(DashboardData data) {
  final progress = topicProgress(data.quizResults);
  final completed = completedTopicKeys(progress, learnTopics.map((t) => t.key));
  final food = data.spendingGroups.where((g) => g.group.key == 'food').firstOrNull;
  final level = data.survival?.level;
  return recommendTopic(
    completedKeys: completed,
    survivalActive: level == SurvivalLevel.survival || level == SurvivalLevel.critical,
    foodSharePercent: food?.percent ?? 0,
    hasBudgets: data.budgetStatuses.isNotEmpty,
    hasSavingsGoals: data.goals.isNotEmpty,
    receivesPtptn: data.allowance?.source == 'ptptn',
  );
}

/// Home card: one suggested topic, or a short "all done" message.
class LearnCard extends StatelessWidget {
  final DashboardData data;
  final VoidCallback onOpen;
  final ValueChanged<String> onOpenTopic;

  const LearnCard({super.key, required this.data, required this.onOpen, required this.onOpenTopic});

  @override
  Widget build(BuildContext context) {
    final rec = learnRecommendationFor(data);
    final topic = rec == null ? null : learnTopicByKey(rec.topicKey);
    const muted = TextStyle(fontSize: AppText.small, color: AppColors.gray600, height: 1.4);

    return GlowCard(
      onTap: topic == null ? onOpen : () => onOpenTopic(topic.key),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(topic == null ? context.s.learn : context.s.tipForYou, style: muted),
          const SizedBox(height: 6),
          Text(
            topic == null ? context.s.allQuizzesPassed : topic.title,
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          if (topic != null) ...[
            const SizedBox(height: 4),
            Text(rec!.reason, style: muted),
            const SizedBox(height: 4),
            Text(context.s.minReadQuestions(topic.minutes, topic.quiz.length), style: muted),
          ],
          const SizedBox(height: 6),
          TextButton(
            onPressed: onOpen,
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(context.s.allTopics,
                style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
