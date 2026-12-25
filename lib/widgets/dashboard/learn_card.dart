import 'package:flutter/material.dart';

import '../../content/learn_content.dart';
import '../../l10n/app_strings.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/learn_progress.dart';
import 'dashboard_card.dart';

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

/// Home card: learning progress and one suggested topic.
class LearnCard extends StatelessWidget {
  final DashboardData data;
  final VoidCallback onOpen;
  final ValueChanged<String> onOpenTopic;

  const LearnCard({super.key, required this.data, required this.onOpen, required this.onOpenTopic});

  @override
  Widget build(BuildContext context) {
    final progress = topicProgress(data.quizResults);
    final done = completedTopicKeys(progress, learnTopics.map((t) => t.key)).length;
    final total = learnTopics.length;
    final rec = learnRecommendationFor(data);
    final topic = rec == null ? null : learnTopicByKey(rec.topicKey);

    return DashboardCard(
      title: context.s.learn,
      icon: Icons.school_outlined,
      onTap: onOpen,
      tapHint: context.s.allTopics,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.s.topicsCompleted(done, total),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
              Text('${(done * 100 / total).round()}%',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.green700)),
            ],
          ),
          const SizedBox(height: 6),
          RoundedProgressBar(value: done / total, color: AppColors.green600, height: 7),
          const SizedBox(height: 12),
          if (topic == null)
            Text(context.s.allQuizzesPassed,
                style: const TextStyle(fontSize: 12.5, color: AppColors.gray700))
          else
            Material(
              color: AppColors.limeBg,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onOpenTopic(topic.key),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(topic.icon, size: 22, color: AppColors.green800),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.s.tipForYou,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green800)),
                            const SizedBox(height: 2),
                            Text(topic.title,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(rec!.reason,
                                style: const TextStyle(fontSize: 12, color: AppColors.gray700, height: 1.35)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.green800),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
