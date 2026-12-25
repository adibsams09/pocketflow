import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/learn_progress.dart';
import '../widgets/dashboard/learn_card.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'article_screen.dart';

/// Financial literacy: all topics grouped, with progress and a suggestion.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  void _open(BuildContext context, String key) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleScreen(topicKey: key)));

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final progress = topicProgress(data?.quizResults ?? const []);
    final done = completedTopicKeys(progress, learnTopics.map((t) => t.key)).length;
    final rec = data == null ? null : learnRecommendationFor(data);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.learn, large: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  // Design A: ring = topics completed.
                  Center(
                    child: BigRing(
                      size: 180,
                      value: done / learnTopics.length,
                      child: RingFigure(
                        label: context.s.financialLiteracy,
                        figure: '$done / ${learnTopics.length}',
                        footer: context.s.topicsCompletedShort,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.s.learnIntro((quizPassMark * 100).round()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.gray600, height: 1.4),
                  ),
                  if (rec != null) ...[
                    const SizedBox(height: 14),
                    InfoBox('${context.s.tipForYou}: ${learnTopicByKey(rec.topicKey)?.title ?? ''}. ${rec.reason}'),
                  ],
                  for (final group in learnGroups) ...[
                    const SizedBox(height: 20),
                    Text(group.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 8),
                    for (final t in learnTopics.where((t) => t.groupKey == group.key))
                      _TopicTile(topic: t, progress: progress[t.key], onTap: () => _open(context, t.key)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  final LearnTopic topic;
  final TopicProgress? progress;
  final VoidCallback onTap;
  const _TopicTile({required this.topic, required this.progress, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final passed = p?.passed ?? false;
    final status = p == null
        ? context.s.notStarted
        : passed
            ? context.s.completedBest(p.bestScore, p.total)
            : context.s.bestTryAgain(p.bestScore, p.total);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                RoundIcon(
                  passed ? Icons.check_rounded : topic.icon,
                  background: passed ? AppColors.green100 : AppColors.surfaceHigh,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(topic.title,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      const SizedBox(height: 2),
                      Text(context.s.minReadQuestions(topic.minutes, topic.quiz.length),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                      const SizedBox(height: 2),
                      Text(status,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: passed ? AppColors.green700 : (p == null ? AppColors.gray500 : AppColors.amber),
                          )),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.gray500),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
