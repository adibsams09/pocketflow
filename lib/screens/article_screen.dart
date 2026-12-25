import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/learn_progress.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'quiz_screen.dart';

/// One financial literacy article, its key points, sources and a quiz button.
class ArticleScreen extends StatelessWidget {
  final String topicKey;
  const ArticleScreen({super.key, required this.topicKey});

  @override
  Widget build(BuildContext context) {
    final topic = learnTopicByKey(topicKey);
    if (topic == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: Column(children: [ScreenHeader(context.s.learn), Text(context.s.topicNotFound)])),
      );
    }
    final data = context.watch<DashboardProvider>().data;
    final progress = topicProgress(data?.quizResults ?? const [])[topic.key];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.learn),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  ScreenTitle(topic.title),
                  const SizedBox(height: 8),
                  Text(context.s.minRead(topic.minutes), style: mutedText),
                  const SizedBox(height: 14),
                  Text(topic.summary,
                      style: const TextStyle(
                          fontSize: AppText.section, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.4)),
                  for (final s in topic.sections) _Section(section: s),
                  const SizedBox(height: 18),
                  _KeyPoints(points: topic.keyPoints),
                  const SizedBox(height: 18),
                  _Sources(sources: topic.sources),
                  const SizedBox(height: 20),
                  if (progress != null) ...[
                    NoteBox(
                      progress.passed
                          ? context.s.completedBestScore(progress.bestScore, progress.total)
                          : context.s.bestScoreTryAgain(progress.bestScore, progress.total),
                      kind: progress.passed ? NoteKind.good : NoteKind.warning,
                    ),
                    const SizedBox(height: 14),
                  ],
                  PrimaryButton(
                    label: progress == null ? context.s.takeQuiz(topic.quiz.length) : context.s.retakeQuiz,
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => QuizScreen(topicKey: topic.key))),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final LearnSection section;
  const _Section({required this.section});

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: AppText.body, color: AppColors.gray700, height: 1.6);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (section.heading != null) ...[
            SectionTitle(section.heading!),
            const SizedBox(height: 8),
          ],
          for (final p in section.paragraphs)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(p, style: body)),
          for (final b in section.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 9, right: 12),
                    child: CircleAvatar(radius: 3, backgroundColor: AppColors.gold),
                  ),
                  Expanded(child: Text(b, style: body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _KeyPoints extends StatelessWidget {
  final List<String> points;
  const _KeyPoints({required this.points});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: context.s.keyPoints,
      child: Column(
        children: [
          for (final (i, p) in points.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check, size: 20, color: AppColors.teal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(p, style: const TextStyle(fontSize: AppText.body, color: AppColors.ink, height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Sources extends StatelessWidget {
  final List<LearnSource> sources;
  const _Sources({required this.sources});

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) {
      return Text(context.s.generalTip, style: mutedText);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.s.sourcesTapToCopy,
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 4),
        for (final s in sources)
          InkWell(
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: s.url));
              if (context.mounted) showAppSnackBar(context, context.s.linkCopied(s.url));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.link, size: 20, color: AppColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: const TextStyle(fontSize: AppText.small, color: AppColors.ink, height: 1.35)),
                        Text(s.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(context.s.infoCheckedOn, style: mutedText),
      ],
    );
  }
}
