import '../l10n/app_strings.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/learn_progress.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

/// Multiple-choice quiz for one topic. Each answer is explained right away;
/// the final score is saved to `quiz_results`.
class QuizScreen extends StatefulWidget {
  final String topicKey;
  const QuizScreen({super.key, required this.topicKey});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _index = 0;
  int? _selected;
  bool _checked = false;
  int _correct = 0;
  bool _finished = false;
  bool _saving = false;
  bool _saved = false;
  String? _saveError;

  /// Display order of the options for each question, shuffled on every
  /// attempt so the right answer is not always in the same place.
  List<List<int>> _orders = const [];

  LearnTopic get _topic => learnTopicByKey(widget.topicKey)!;

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  void _shuffle() {
    final topic = learnTopicByKey(widget.topicKey);
    if (topic == null) return;
    final random = Random();
    _orders = [
      for (final q in topic.quiz) List<int>.generate(q.options.length, (i) => i)..shuffle(random),
    ];
  }

  void _check() {
    if (_selected == null) return;
    setState(() {
      _checked = true;
      if (_selected == _topic.quiz[_index].answer) _correct++;
    });
  }

  void _next() {
    if (_index + 1 < _topic.quiz.length) {
      setState(() {
        _index++;
        _selected = null;
        _checked = false;
      });
    } else {
      setState(() => _finished = true);
      _save();
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await context
          .read<DashboardProvider>()
          .saveQuizResult(quizKey: _topic.key, score: _correct, total: _topic.quiz.length);
      if (mounted) setState(() => _saved = true);
    } catch (e) {
      if (mounted) setState(() => _saveError = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _restart() {
    setState(() {
      _shuffle();
      _index = 0;
      _selected = null;
      _checked = false;
      _correct = 0;
      _finished = false;
      _saved = false;
      _saveError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (learnTopicByKey(widget.topicKey) == null) {
      return Scaffold(body: SafeArea(child: Column(children: [ScreenHeader(context.s.quiz), Text(context.s.topicNotFound)])));
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.quizTitle(_topic.title)),
            Expanded(child: _finished ? _result() : _question()),
          ],
        ),
      ),
    );
  }

  Widget _question() {
    final q = _topic.quiz[_index];
    final total = _topic.quiz.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        Text(context.s.questionOf(_index + 1, total),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray600)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: (_index + (_checked ? 1 : 0)) / total,
            minHeight: 10,
            color: AppColors.gold,
            backgroundColor: AppColors.gray200,
          ),
        ),
        const SizedBox(height: 18),
        Text(q.question,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.35)),
        const SizedBox(height: 16),
        for (final i in _orders[_index]) _option(q, i),
        if (_checked) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _selected == q.answer ? AppColors.green50 : AppColors.redBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_selected == q.answer ? context.s.correct : context.s.notQuite,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _selected == q.answer ? AppColors.green700 : AppColors.red,
                    )),
                const SizedBox(height: 4),
                Text(q.explanation, style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.45)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        PrimaryButton(
          label: !_checked
              ? context.s.checkAnswer
              : (_index + 1 < total ? context.s.nextQuestion : context.s.seeMyScore),
          onPressed: !_checked ? (_selected == null ? null : _check) : _next,
        ),
      ],
    );
  }

  Widget _option(QuizQuestion q, int i) {
    final isSelected = _selected == i;
    final isAnswer = q.answer == i;
    Color border = AppColors.gray200;
    Color fill = AppColors.surface;
    IconData? icon;
    Color iconColor = AppColors.gray500;
    if (_checked && isAnswer) {
      border = AppColors.green600;
      fill = AppColors.green50;
      icon = Icons.check_circle;
      iconColor = AppColors.green700;
    } else if (_checked && isSelected) {
      border = AppColors.red;
      fill = AppColors.redBg;
      icon = Icons.cancel;
      iconColor = AppColors.red;
    } else if (isSelected) {
      border = AppColors.green700;
      fill = AppColors.green50;
      icon = Icons.radio_button_checked;
      iconColor = AppColors.green700;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _checked ? null : () => setState(() => _selected = i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              border: Border.all(color: border, width: isSelected || (_checked && isAnswer) ? 1.6 : 1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(icon ?? Icons.radio_button_unchecked, size: 20, color: iconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(q.options[i],
                      style: const TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.35)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _result() {
    final total = _topic.quiz.length;
    final passed = isQuizPassed(_correct, total);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        // Design A: the score inside a ring.
        Center(
          child: BigRing(
            value: _correct / total,
            color: passed ? AppColors.gold : AppColors.amber,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(passed ? Icons.emoji_events_outlined : Icons.refresh,
                    size: 34, color: passed ? AppColors.gold : AppColors.amber),
                const SizedBox(height: 4),
                Text('$_correct / $total',
                    style: const TextStyle(
                        fontFamily: AppFonts.display, fontSize: 34, fontWeight: FontWeight.w700, color: AppColors.white)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const SizedBox(height: 6),
        Text(
          passed
              ? context.s.topicComplete(_topic.title)
              : context.s.almostNeed((quizPassMark * total).ceil()),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.gray700, height: 1.45),
        ),
        const SizedBox(height: 14),
        if (_saving)
          Center(
            child: Text(context.s.savingScore, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600)),
          )
        else if (_saveError != null) ...[
          ErrorBanner(_saveError!),
          const SizedBox(height: 8),
          SecondaryButton(label: context.s.trySavingAgain, onPressed: _save),
        ] else if (_saved)
          Center(
            child: Text(context.s.scoreSaved, style: const TextStyle(fontSize: 12.5, color: AppColors.green700)),
          ),
        const SizedBox(height: 20),
        PrimaryButton(label: context.s.backToArticle, onPressed: () => Navigator.of(context).pop()),
        const SizedBox(height: 10),
        SecondaryButton(label: context.s.tryAgain, onPressed: _saving ? null : _restart),
      ],
    );
  }
}
