import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/content/learn_content.dart';
import 'package:mybudget_flutter/models/learn_topic.dart';
import 'package:mybudget_flutter/utils/learn_progress.dart';

QuizResult r(String key, int score, int total, [int day = 1]) =>
    QuizResult(quizKey: key, score: score, total: total, completedAt: DateTime(2026, 12, day));

void main() {
  group('Learn content', () {
    test('has 12 topics with unique keys in 5 groups', () {
      expect(learnTopics.length, 12);
      expect(learnTopics.map((t) => t.key).toSet().length, 12);
      expect(learnGroups.length, 5);
      for (final g in learnGroups) {
        final expected = g.key == 'invest' ? 4 : 2;
        expect(learnTopics.where((t) => t.groupKey == g.key).length, expected, reason: g.key);
      }
      for (final t in learnTopics) {
        expect(learnGroups.any((g) => g.key == t.groupKey), isTrue, reason: t.key);
      }
    });

    test('every investment article ends with the disclaimer', () {
      for (final t in learnTopics.where((t) => t.groupKey == 'invest')) {
        expect(t.sections.last.heading, 'Penafian', reason: t.key);
      }
    });

    test('every quiz question is well formed', () {
      for (final t in learnTopics) {
        expect(t.quiz.length, inInclusiveRange(3, 5), reason: t.key);
        expect(t.sections, isNotEmpty, reason: t.key);
        expect(t.keyPoints, isNotEmpty, reason: t.key);
        for (final q in t.quiz) {
          expect(q.options.length, greaterThanOrEqualTo(3), reason: q.question);
          expect(q.options.toSet().length, q.options.length, reason: 'duplicate option: ${q.question}');
          expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.question);
          expect(q.explanation.trim(), isNotEmpty, reason: q.question);
        }
      }
    });

    test('sources use https links', () {
      for (final t in learnTopics) {
        for (final s in t.sources) {
          expect(s.url.startsWith('https://'), isTrue, reason: s.url);
        }
      }
    });

    test('learnTopicByKey finds topics and returns null for unknown keys', () {
      expect(learnTopicByKey('ptptn_smart')?.title, 'Urus Wang PTPTN dengan Bijak');
      expect(learnTopicByKey('nope'), isNull);
    });
  });

  group('Quiz pass mark (60%)', () {
    test('3 of 5 passes, 2 of 5 does not', () {
      expect(isQuizPassed(3, 5), isTrue);
      expect(isQuizPassed(5, 5), isTrue);
      expect(isQuizPassed(2, 5), isFalse);
      expect(isQuizPassed(0, 0), isFalse);
    });
  });

  group('Topic progress', () {
    test('keeps the best score and counts attempts', () {
      final p = topicProgress([r('a', 2, 5), r('a', 4, 5, 2), r('a', 3, 5, 3), r('b', 1, 5)]);
      expect(p['a']!.bestScore, 4);
      expect(p['a']!.attempts, 3);
      expect(p['a']!.passed, isTrue);
      expect(p['b']!.passed, isFalse);
    });

    test('completed keys ignore failed and unknown topics', () {
      final p = topicProgress([r('budget_basics', 5, 5), r('needs_wants', 1, 5), r('old_topic', 5, 5)]);
      expect(completedTopicKeys(p, learnTopics.map((t) => t.key)), {'budget_basics'});
    });
  });

  group('Recommended topic', () {
    LearnRecommendation? rec({
      Set<String> done = const {},
      bool survival = false,
      double food = 0,
      bool budgets = true,
      bool goals = true,
      bool ptptn = false,
    }) =>
        recommendTopic(
          completedKeys: done,
          survivalActive: survival,
          foodSharePercent: food,
          hasBudgets: budgets,
          hasSavingsGoals: goals,
          receivesPtptn: ptptn,
        );

    test('Survival Mode suggests the emergency fund first', () {
      expect(rec(survival: true, ptptn: true, food: 60)?.topicKey, 'emergency_fund');
    });

    test('PTPTN, then high food spending, then no budget, then no goals', () {
      expect(rec(ptptn: true, food: 60)?.topicKey, 'ptptn_smart');
      final food = rec(food: 45.4);
      expect(food?.topicKey, 'campus_saving');
      expect(food?.reason, contains('45%'));
      expect(rec(budgets: false)?.topicKey, 'budget_basics');
      expect(rec(goals: false)?.topicKey, 'saving_goals');
    });

    test('food share below 40% does not trigger the campus tip', () {
      expect(rec(food: 39.9)?.topicKey, 'budget_basics'); // falls back to the first open topic
    });

    test('completed topics are skipped', () {
      expect(rec(survival: true, done: {'emergency_fund'})?.topicKey, 'budget_basics');
      expect(rec(done: {'budget_basics', 'needs_wants'})?.topicKey, 'ptptn_smart');
    });

    test('returns null when every topic is completed', () {
      expect(rec(done: learnTopics.map((t) => t.key).toSet(), survival: true), isNull);
    });
  });
}
