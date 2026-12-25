import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/learn_progress.dart';
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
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
    final tip = rec == null ? null : learnTopicByKey(rec.topicKey);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.financialLiteracy),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  GlowCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: '$done / ${learnTopics.length}',
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                                fontFeatures: AppText.tabular),
                            children: [TextSpan(text: '  ${context.s.topicsCompletedShort}', style: mutedText)],
                          ),
                        ),
                        const SizedBox(height: 10),
                        RoundedProgressBar(value: done / learnTopics.length, color: AppColors.teal, height: 14),
                        const SizedBox(height: 12),
                        Text(context.s.learnIntro((quizPassMark * 100).round()), style: mutedText),
                      ],
                    ),
                  ),
                  if (tip != null) ...[
                    const SizedBox(height: 22),
                    SectionTitle(context.s.tipForYou),
                    const SizedBox(height: 6),
                    Text(rec!.reason, style: mutedText),
                    const SizedBox(height: 4),
                    _TopicTile(topic: tip, progress: progress[tip.key], onTap: () => _open(context, tip.key)),
                  ],
                  for (final group in learnGroups) ...[
                    const SizedBox(height: 22),
                    SectionTitle(group.title),
                    const SizedBox(height: 6),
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
    if (p == null) {
      return NavRow(
        icon: topic.icon,
        title: topic.title,
        subtitle: context.s.minReadQuestions(topic.minutes, topic.quiz.length),
        onTap: onTap,
      );
    }
    return NavRow(
      icon: p.passed ? Icons.check_rounded : Icons.refresh,
      iconColor: p.passed ? AppColors.teal : AppColors.orange,
      title: topic.title,
      subtitle: p.passed ? context.s.completedBest(p.bestScore, p.total) : context.s.bestTryAgain(p.bestScore, p.total),
      onTap: onTap,
    );
  }
}
