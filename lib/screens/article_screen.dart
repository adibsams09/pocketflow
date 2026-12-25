import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/learn_progress.dart';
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
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: AppColors.green100, borderRadius: BorderRadius.circular(13)),
                        child: Icon(topic.icon, color: AppColors.green700),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(context.s.minRead(topic.minutes),
                            style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(topic.title,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.2)),
                  const SizedBox(height: 6),
                  Text(topic.summary, style: const TextStyle(fontSize: 14, color: AppColors.gray700, height: 1.45)),
                  for (final s in topic.sections) _Section(section: s),
                  const SizedBox(height: 18),
                  _KeyPoints(points: topic.keyPoints),
                  const SizedBox(height: 18),
                  _Sources(sources: topic.sources),
                  const SizedBox(height: 20),
                  if (progress != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        progress.passed
                            ? context.s.completedBestScore(progress.bestScore, progress.total)
                            : context.s.bestScoreTryAgain(progress.bestScore, progress.total),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: progress.passed ? AppColors.green700 : AppColors.amber,
                        ),
                      ),
                    ),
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
    const body = TextStyle(fontSize: 14, color: AppColors.gray700, height: 1.55);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (section.heading != null) ...[
            Text(section.heading!,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 6),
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
                    padding: EdgeInsets.only(top: 8, right: 10),
                    child: CircleAvatar(radius: 3, backgroundColor: AppColors.green600),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.s.keyPoints,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.green800)),
          const SizedBox(height: 8),
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check, size: 16, color: AppColors.green700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(p, style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.4)),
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
      return Text(context.s.generalTip,
          style: const TextStyle(fontSize: 11.5, color: AppColors.gray500));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.s.sourcesTapToCopy,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.gray700)),
        const SizedBox(height: 6),
        for (final s in sources)
          InkWell(
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: s.url));
              if (context.mounted) showAppSnackBar(context, context.s.linkCopied(s.url));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.link, size: 16, color: AppColors.green700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: const TextStyle(fontSize: 12.5, color: AppColors.ink)),
                        Text(s.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(context.s.infoCheckedOn,
            style: const TextStyle(fontSize: 11, color: AppColors.gray500, height: 1.35)),
      ],
    );
  }
}
