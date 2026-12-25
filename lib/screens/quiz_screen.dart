import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../content/learn_content.dart';
import '../l10n/app_strings.dart';
import '../models/learn_topic.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/learn_progress.dart';
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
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

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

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
    // The explanation is below the answers: bring it into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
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
            ScreenHeader(context.s.quiz),
            Expanded(child: _finished ? _result() : _question()),
          ],
        ),
      ),
    );
  }

  Widget _question() {
    final q = _topic.quiz[_index];
    final total = _topic.quiz.length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            // A new list for every question starts at the top again.
            key: ValueKey(_index),
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            children: [
              Text('${_topic.title} · ${context.s.questionOf(_index + 1, total)}', style: mutedText),
              const SizedBox(height: 10),
              RoundedProgressBar(value: (_index + (_checked ? 1 : 0)) / total, color: AppColors.gold, height: 10),
              const SizedBox(height: 20),
              Text(q.question,
                  style: const TextStyle(
                      fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.35)),
              const SizedBox(height: 16),
              for (final i in _orders[_index]) _option(q, i),
              if (_checked) ...[const SizedBox(height: 6), _explanation(q)],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: PrimaryButton(
            label: !_checked
                ? context.s.checkAnswer
                : (_index + 1 < total ? context.s.nextQuestion : context.s.seeMyScore),
            onPressed: !_checked ? (_selected == null ? null : _check) : _next,
          ),
        ),
      ],
    );
  }

  Widget _explanation(QuizQuestion q) {
    final right = _selected == q.answer;
    final color = right ? AppColors.onTealBg : AppColors.onRedBg;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: right ? AppColors.tealBg : AppColors.redBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(right ? context.s.correct : context.s.notQuite,
              style: TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 4),
          Text(q.explanation, style: TextStyle(fontSize: AppText.body, color: color, height: 1.45)),
        ],
      ),
    );
  }

  Widget _option(QuizQuestion q, int i) {
    final isSelected = _selected == i;
    final isAnswer = q.answer == i;
    final (border, fill, icon, thick) = switch ((_checked, isAnswer, isSelected)) {
      (true, true, _) => (AppColors.teal, AppColors.tealBg, Icons.check, true),
      (true, false, true) => (AppColors.red, AppColors.redBg, Icons.close, true),
      (false, _, true) => (AppColors.gold, AppColors.green100, null, true),
      _ => (AppColors.fieldBorder, AppColors.surface, null, false),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: border, width: thick ? 2 : 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _checked ? null : () => setState(() => _selected = i),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(q.options[i],
                        style: const TextStyle(
                            fontSize: AppText.body, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.35)),
                  ),
                  if (icon != null) ...[const SizedBox(width: 10), Icon(icon, size: 22, color: border)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _result() {
    final total = _topic.quiz.length;
    final passed = isQuizPassed(_correct, total);
    final color = passed ? AppColors.teal : AppColors.orange;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
                    child: Icon(passed ? Icons.check_rounded : Icons.refresh, size: 44, color: color),
                  ),
                  const SizedBox(height: 16),
                  Text('$_correct / $total',
                      style: const TextStyle(
                          fontSize: AppText.figure,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          fontFeatures: AppText.tabular)),
                  const SizedBox(height: 12),
                  Text(
                    passed ? context.s.topicComplete(_topic.title) : context.s.almostNeed((quizPassMark * total).ceil()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: AppText.section, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  if (_saving)
                    Text(context.s.savingScore, style: mutedText)
                  else if (_saveError != null) ...[
                    ErrorBanner(_saveError!),
                    const SizedBox(height: 10),
                    SecondaryButton(label: context.s.trySavingAgain, onPressed: _save),
                  ] else if (_saved)
                    Text(context.s.scoreSaved, style: mutedText),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              PrimaryButton(label: context.s.backToArticle, onPressed: () => Navigator.of(context).pop()),
              const SizedBox(height: 12),
              SecondaryButton(label: context.s.tryAgain, onPressed: _saving ? null : _restart),
            ],
          ),
        ),
      ],
    );
  }
}
