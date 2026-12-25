import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/auto_budget.dart';

final today = DateTime(2026, 12, 1);

AllowancePeriod allowance(int cents, {int commitments = 0, int reserved = 0}) => AllowancePeriod(
      source: 'family_allowance',
      amountCents: cents,
      receivedDate: DateTime(2026, 12, 1),
      nextAllowanceDate: DateTime(2027, 1, 1),
      commitmentsCents: commitments,
      reservedSavingsCents: reserved,
    );

SavingsGoal goal(int target, {int saved = 0, DateTime? date, bool done = false}) => SavingsGoal(
      id: 'g$target',
      name: 'Goal $target',
      templateKey: null,
      targetCents: target,
      targetDate: date,
      isCompleted: done,
      savedCents: saved,
    );

var _id = 0;
TransactionRecord expense(int cents, DateTime date, String key, {bool essential = true}) {
  _id++;
  return TransactionRecord(
    id: 't$_id',
    type: 'expense',
    categoryId: 'c',
    amountCents: cents,
    title: 'x',
    note: null,
    date: date,
    categoryName: key,
    categoryKey: key,
    categoryIcon: 'more_horiz',
    isEssential: essential,
  );
}

/// [target] defaults to 0 (save nothing extra) so the Phase 5.1 tests keep
/// their numbers; pass [suggested] true to follow the app's suggestion.
AutoBudgetResult? calc({
  AllowancePeriod? a,
  SemesterPlan? p,
  List<SavingsGoal> goals = const [],
  List<TransactionRecord> txs = const [],
  int target = 0,
  bool suggested = false,
}) =>
    calculateAutoBudget(
      allowance: a,
      plan: p,
      goals: goals,
      transactions: txs,
      today: today,
      savingsTargetCents: suggested ? null : target,
    );

void main() {
  group('Money per month', () {
    test('no allowance and no plan gives no automatic budget', () {
      expect(calc(), isNull);
    });

    test('monthly allowance after commitments becomes the overall budget', () {
      final r = calc(a: allowance(120000, commitments: 30000))!;
      expect(r.moneyMonthlyCents, 90000);
      expect(r.spendableCents, 90000);
    });

    test('only the overall budget is automatic (whole ringgit)', () {
      final r = calc(a: allowance(80050))!;
      expect(r.spendableCents, 80000);
    });

    test('semester plan only: PTPTN minus fees, spread per month', () {
      final p = SemesterPlan(
        name: 'Sem',
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2027, 2, 28), // 151 days
        ptptnScholarshipCents: 300000,
        tuitionCents: 50000,
      );
      final r = calc(p: p)!;
      expect(r.semesterMonthlyCents, 250000 * 30 ~/ 151);
      expect(r.spendableCents, 49600);
    });

    test('plan allowance is not counted twice when an allowance record exists', () {
      final p = SemesterPlan(
        name: 'Sem',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 30), // 30 days
        allowanceCents: 100000,
        ptptnScholarshipCents: 60000,
      );
      final r = calc(a: allowance(80000), p: p)!;
      expect(r.semesterMonthlyCents, 60000);
      expect(r.moneyMonthlyCents, 140000);
    });

    test('an ended semester plan is ignored', () {
      final ended = SemesterPlan(name: 'Old', startDate: DateTime(2026, 3, 1), endDate: DateTime(2026, 7, 31));
      expect(calc(p: ended), isNull);
    });
  });

  group('Savings goals', () {
    test('monthly saving rounds up over the months left', () {
      expect(monthlyGoalSavingCents(goal(60000, date: DateTime(2027, 3, 1)), today), 20000); // 90 days = 3 months
      expect(monthlyGoalSavingCents(goal(10000, date: DateTime(2027, 1, 31)), today), 3334); // 61 days = 3 months
      expect(monthlyGoalSavingCents(goal(10000, saved: 4000, date: DateTime(2026, 12, 20)), today), 6000);
    });

    test('goals without a date, completed or past are not deducted', () {
      expect(monthlyGoalSavingCents(goal(50000), today), 0);
      expect(monthlyGoalSavingCents(goal(50000, date: DateTime(2027, 6, 1), done: true), today), 0);
      expect(monthlyGoalSavingCents(goal(50000, date: DateTime(2026, 11, 1)), today), 0);
      expect(monthlyGoalSavingCents(goal(50000, saved: 50000, date: DateTime(2027, 6, 1)), today), 0);
    });

    test('goal savings are taken out before the budget is split', () {
      final r = calc(a: allowance(80000), goals: [goal(60000, date: DateTime(2027, 3, 1))])!;
      expect(r.goalSavingsCents, 20000);
      expect(r.spendableCents, 60000);
      expect(r.goalsCapped, isFalse);
    });

    test('goal savings are capped at half of the money', () {
      final r = calc(a: allowance(80000), goals: [goal(300000, date: DateTime(2026, 12, 31))])!;
      expect(r.goalSavingsNeededCents, 300000);
      expect(r.goalSavingsCents, 40000);
      expect(r.goalsCapped, isTrue);
      expect(r.spendableCents, 40000);
    });
  });

  group('Monthly savings target (Phase 5.2)', () {
    test('suggestion is 10% and the reasonable maximum 20% before there are records', () {
      final a = savingsAdvice(83700);
      expect(a.suggestedCents, 8000); // RM83.70 -> RM80
      expect(a.maxReasonableCents, 16000); // RM167.40 -> RM160
      expect(a.essentialsFromRecords, isFalse);
      expect(a.isReasonable(5000), isTrue);
      expect(a.isReasonable(40000), isFalse);
    });

    test('with records, essentials come from actual essential spending', () {
      final a = savingsAdvice(100000, essentialsFromRecordsCents: 95000);
      expect(a.maxReasonableCents, 5000);
      expect(a.suggestedCents, 5000); // 10% = RM100, limited to the maximum
      final none = savingsAdvice(50000, essentialsFromRecordsCents: 60000);
      expect(none.maxReasonableCents, 0);
      expect(none.suggestedCents, 0);
    });

    test('essential spending is averaged over full months with 5+ expenses', () {
      final nov = DateTime(2026, 11, 10);
      final txs = [
        for (var i = 0; i < 4; i++) expense(10000, nov, 'campus_food'),
        expense(5000, nov, 'entertainment', essential: false),
        expense(500000, nov, 'tuition_fees'),
      ];
      expect(essentialMonthlyCents(txs, today), 40000);
      expect(essentialMonthlyCents(txs.take(3).toList(), today), isNull);
    });

    test('user example: RM50 target is taken out before the budget is split', () {
      final r = calc(a: allowance(83700), target: 5000)!;
      expect(r.isCustomTarget, isTrue);
      expect(r.targetReasonable, isTrue);
      expect(r.savingsCents, 5000);
      expect(r.spendableCents, 78700);
    });

    test('no own target follows the suggestion', () {
      final r = calc(a: allowance(83700), suggested: true)!;
      expect(r.isCustomTarget, isFalse);
      expect(r.savingsTargetCents, 8000);
      expect(r.spendableCents, 75700);
    });

    test('an unreasonable target is kept but flagged', () {
      final r = calc(a: allowance(83700), target: 40000)!;
      expect(r.targetReasonable, isFalse);
      expect(r.advice.maxReasonableCents, 16000);
      expect(r.savingsCents, 40000);
      expect(r.spendableCents, 43700);
    });

    test('the target includes goals: the larger amount is set aside', () {
      final goals = [goal(60000, date: DateTime(2027, 3, 1))]; // RM200 a month
      final r = calc(a: allowance(80000), goals: goals, target: 5000)!;
      expect(r.goalsExceedTarget, isTrue);
      expect(r.savingsCents, 20000);
      final bigger = calc(a: allowance(80000), goals: goals, target: 30000)!;
      expect(bigger.goalsExceedTarget, isFalse);
      expect(bigger.savingsCents, 30000);
    });

    test('a target larger than the money leaves no budget', () {
      final r = calc(a: allowance(30000), target: 50000)!;
      expect(r.savingsCents, 30000);
      expect(r.spendableCents, 0);
    });
  });

  group('Semester savings projection', () {
    test('a new semester: target × every month', () {
      final p = SemesterPlan(name: 'Sem', startDate: DateTime(2026, 12, 1), endDate: DateTime(2027, 3, 31));
      final r = projectSemesterSavings(plan: p, moneyMonthlyCents: 83700, targetCents: 5000, transactions: const [], today: today)!;
      expect(r.totalMonths, 4);
      expect(r.remainingMonths, 4);
      expect(r.plannedTotalCents, 20000);
      expect(r.projectedTotalCents, 20000);
      expect(r.pastMonths, isEmpty);
    });

    test('past months use money per month minus expenses (fees left out)', () {
      final p = SemesterPlan(name: 'Sem', startDate: DateTime(2026, 10, 1), endDate: DateTime(2027, 2, 28));
      final txs = [
        expense(70000, DateTime(2026, 10, 5), 'campus_food'),
        expense(500000, DateTime(2026, 10, 2), 'tuition_fees'),
        expense(78000, DateTime(2026, 11, 5), 'campus_food'),
        expense(99999, DateTime(2026, 12, 1), 'campus_food'), // this month: not counted yet
      ];
      final r = projectSemesterSavings(plan: p, moneyMonthlyCents: 80000, targetCents: 5000, transactions: txs, today: today)!;
      expect(r.totalMonths, 5);
      expect(r.pastMonths.map((m) => m.savedCents), [10000, 2000]);
      expect(r.pastMonths.map((m) => m.onTrack), [true, false]);
      expect(r.savedSoFarCents, 12000);
      expect(r.remainingMonths, 3);
      expect(r.projectedTotalCents, 27000);
      expect(r.onTrack, isTrue);
    });

    test('no plan or an ended plan gives no projection', () {
      expect(projectSemesterSavings(plan: null, moneyMonthlyCents: 1, targetCents: 1, transactions: const [], today: today), isNull);
      final ended = SemesterPlan(name: 'Old', startDate: DateTime(2026, 3, 1), endDate: DateTime(2026, 7, 31));
      expect(projectSemesterSavings(plan: ended, moneyMonthlyCents: 1, targetCents: 1, transactions: const [], today: today), isNull);
    });
  });
}
