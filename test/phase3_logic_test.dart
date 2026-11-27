import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/app_notification.dart';
import 'package:mybudget_flutter/models/monthly_budget.dart';
import 'package:mybudget_flutter/models/recurring_transaction.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/alert_rules.dart';
import 'package:mybudget_flutter/utils/budget_calculator.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/pattern_detector.dart';
import 'package:mybudget_flutter/utils/recurring_scheduler.dart';

int _n = 0;

TransactionRecord tx(
  int cents,
  DateTime date, {
  String type = 'expense',
  String categoryId = 'food',
  String name = 'Campus Food and Drinks',
  String? recurringId,
}) {
  _n++;
  return TransactionRecord(
    id: 'tx$_n',
    type: type,
    categoryId: categoryId,
    amountCents: cents,
    title: name,
    note: null,
    date: date,
    categoryName: name,
    categoryKey: null,
    categoryIcon: 'more_horiz',
    isEssential: true,
    source: recurringId == null ? 'manual' : 'recurring',
    recurringId: recurringId,
  );
}

MonthlyBudget budget(int limit, {String? categoryId, String? name}) => MonthlyBudget(
      id: 'b-${categoryId ?? 'overall'}',
      month: DateTime(2026, 11, 1),
      categoryId: categoryId,
      limitCents: limit,
      categoryName: name,
    );

RecurringTransaction recurring({
  required DateTime start,
  DateTime? next,
  RecurringFrequency frequency = RecurringFrequency.monthly,
  bool active = true,
  String categoryId = 'rent',
  int amount = 20000,
}) =>
    RecurringTransaction(
      id: 'r1',
      type: 'expense',
      categoryId: categoryId,
      amountCents: amount,
      title: 'House rent',
      frequency: frequency,
      startDate: start,
      nextDueDate: next ?? start,
      isActive: active,
    );

void main() {
  group('Budget levels (80% / 100% / exceeded)', () {
    test('levelFor', () {
      expect(budgetLevelFor(7999, 10000), BudgetLevel.ok);
      expect(budgetLevelFor(8000, 10000), BudgetLevel.near);
      expect(budgetLevelFor(9999, 10000), BudgetLevel.near);
      expect(budgetLevelFor(10000, 10000), BudgetLevel.reached);
      expect(budgetLevelFor(10001, 10000), BudgetLevel.exceeded);
      expect(budgetLevelFor(0, 0), BudgetLevel.ok);
    });

    test('overall budget counts all expenses, category budget only its category', () {
      final statuses = calculateBudgetStatuses(
        budgets: [budget(30000, categoryId: 'food', name: 'Campus Food and Drinks'), budget(100000)],
        transactions: [
          tx(25000, DateTime(2026, 11, 3)),
          tx(10000, DateTime(2026, 11, 4), categoryId: 'transport', name: 'Transportation'),
          tx(50000, DateTime(2026, 11, 5), type: 'income', categoryId: 'ptptn', name: 'PTPTN'),
          tx(9999, DateTime(2026, 10, 30)), // last month
        ],
        month: DateTime(2026, 11, 20),
      );
      expect(statuses.first.budget.isOverall, isTrue); // overall listed first
      expect(statuses.first.spentCents, 35000);
      expect(statuses.first.remainingCents, 65000);
      final food = statuses[1];
      expect(food.spentCents, 25000);
      expect(food.percent, closeTo(83.3, 0.1));
      expect(food.level, BudgetLevel.near);
    });
  });

  group('Recurring scheduler', () {
    test('monthly keeps the day of month, clamping short months', () {
      final start = DateTime(2026, 1, 31);
      var d = start;
      final seen = <DateTime>[];
      for (var i = 0; i < 4; i++) {
        d = nextOccurrence(current: d, start: start, frequency: RecurringFrequency.monthly);
        seen.add(d);
      }
      expect(seen, [DateTime(2026, 2, 28), DateTime(2026, 3, 31), DateTime(2026, 4, 30), DateTime(2026, 5, 31)]);
    });

    test('monthly across the year end', () {
      expect(
        nextOccurrence(current: DateTime(2026, 12, 15), start: DateTime(2026, 1, 15), frequency: RecurringFrequency.monthly),
        DateTime(2027, 1, 15),
      );
    });

    test('weekly adds 7 days', () {
      expect(
        nextOccurrence(current: DateTime(2026, 11, 27), start: DateTime(2026, 11, 6), frequency: RecurringFrequency.weekly),
        DateTime(2026, 12, 4),
      );
    });

    test('records missed occurrences up to today and moves the next due date', () {
      final r = recurring(start: DateTime(2026, 9, 1));
      final due = dueOccurrences(r, DateTime(2026, 11, 27));
      expect(due.dates, [DateTime(2026, 9, 1), DateTime(2026, 10, 1), DateTime(2026, 11, 1)]);
      expect(due.nextDueDate, DateTime(2026, 12, 1));
    });

    test('due today is included; future is not', () {
      expect(dueOccurrences(recurring(start: DateTime(2026, 11, 27)), DateTime(2026, 11, 27)).dates.length, 1);
      expect(dueOccurrences(recurring(start: DateTime(2026, 11, 28)), DateTime(2026, 11, 27)).dates, isEmpty);
    });

    test('paused items and the safety limit', () {
      expect(dueOccurrences(recurring(start: DateTime(2026, 1, 1), active: false), DateTime(2026, 11, 27)).dates,
          isEmpty);
      final weekly = recurring(start: DateTime(2025, 1, 1), frequency: RecurringFrequency.weekly);
      final due = dueOccurrences(weekly, DateTime(2026, 11, 27));
      expect(due.dates.length, maxOccurrencesPerRun);
      expect(due.nextDueDate, DateTime(2025, 3, 26)); // continues next time
    });
  });

  group('Pattern detection', () {
    final today = DateTime(2026, 11, 27);

    test('same category, similar amount and day in the last two months -> suggestion', () {
      final s = detectMonthlyPatterns(
        transactions: [
          tx(20000, DateTime(2026, 9, 2), categoryId: 'rent', name: 'House Rental'),
          tx(21000, DateTime(2026, 10, 1), categoryId: 'rent', name: 'House Rental'), // +5%, 1 day apart
          tx(3500, DateTime(2026, 10, 5), categoryId: 'data', name: 'Internet and Mobile Data'), // only one month
        ],
        recurring: const [],
        today: today,
      );
      expect(s.length, 1);
      expect(s.first.categoryId, 'rent');
      expect(s.first.amountCents, 21000);
      expect(s.first.dayOfMonth, 1);
    });

    test('different amount (>10%) or day (>3 days) is not a pattern', () {
      expect(
        detectMonthlyPatterns(
          transactions: [
            tx(20000, DateTime(2026, 9, 1), categoryId: 'rent'),
            tx(25000, DateTime(2026, 10, 1), categoryId: 'rent'),
            tx(3500, DateTime(2026, 9, 1), categoryId: 'data'),
            tx(3500, DateTime(2026, 10, 10), categoryId: 'data'),
          ],
          recurring: const [],
          today: today,
        ),
        isEmpty,
      );
    });

    test('ignores generated records and expenses already covered by a recurring item', () {
      expect(
        detectMonthlyPatterns(
          transactions: [
            tx(20000, DateTime(2026, 9, 1), categoryId: 'rent', recurringId: 'r1'),
            tx(20000, DateTime(2026, 10, 1), categoryId: 'rent', recurringId: 'r1'),
          ],
          recurring: const [],
          today: today,
        ),
        isEmpty,
      );
      expect(
        detectMonthlyPatterns(
          transactions: [
            tx(20000, DateTime(2026, 9, 1), categoryId: 'rent'),
            tx(20000, DateTime(2026, 10, 1), categoryId: 'rent'),
          ],
          recurring: [recurring(start: DateTime(2026, 11, 1))],
          today: today,
        ),
        isEmpty,
      );
    });
  });

  group('Alert rules', () {
    final today = DateTime(2026, 11, 27);

    test('only the highest budget level is alerted, with a unique key per month', () {
      final drafts = buildAlerts(
        today: today,
        budgets: [
          BudgetStatus(budget(100000), 85000), // near
          BudgetStatus(budget(30000, categoryId: 'food', name: 'Food'), 32000), // exceeded
          BudgetStatus(budget(10000, categoryId: 'fun', name: 'Fun'), 2000), // ok
        ],
        goals: const [],
      );
      expect(drafts.map((d) => d.dedupeKey), [
        'budget_80:2026-11:overall',
        'budget_exceeded:2026-11:food',
      ]);
      expect(drafts[1].message, contains('RM 20.00 over'));
    });

    test('low allowance alert only for survival or critical', () {
      SurvivalAssessment a(int daily, int remaining) => assessSurvival(
          remainingCents: remaining, dailyLimitCents: daily, plannedDailyCents: 2000, daysRemaining: 10);

      List<NotificationDraft> run(SurvivalAssessment s) => buildAlerts(
            today: today,
            budgets: const [],
            survival: s,
            survivalSourceLabel: 'allowance',
            survivalPeriodId: 'p1',
            goals: const [],
          );

      expect(run(a(1500, 15000)), isEmpty); // caution
      expect(run(a(800, 8000)).single.dedupeKey, 'low_allowance:p1:survival');
      expect(run(a(0, -100)).single.dedupeKey, 'low_allowance:p1:critical');
    });

    test('savings and semester reminders within 7 days', () {
      const goal = SavingsGoal(
        id: 'g1',
        name: 'New Laptop',
        templateKey: 'new_laptop',
        targetCents: 300000,
        targetDate: null,
        isCompleted: false,
        savedCents: 100000,
      );
      final near = SavingsGoal(
        id: 'g2',
        name: 'Graduation',
        templateKey: null,
        targetCents: 50000,
        targetDate: DateTime(2026, 12, 2),
        isCompleted: false,
        savedCents: 10000,
      );
      final far = SavingsGoal(
        id: 'g3',
        name: 'Travel',
        templateKey: null,
        targetCents: 50000,
        targetDate: DateTime(2027, 1, 30),
        isCompleted: false,
        savedCents: 0,
      );
      final plan = SemesterPlan(
        id: 's1',
        name: 'Semester 5',
        startDate: DateTime(2026, 9, 1),
        endDate: DateTime(2026, 11, 30),
        allowanceCents: 100000,
      );
      final summary = calculateSemester(plan: plan, transactions: const [], today: today);

      final drafts = buildAlerts(
        today: today,
        budgets: const [],
        goals: [goal, near, far],
        semesterPlan: plan,
        semesterSummary: summary,
      );
      expect(drafts.map((d) => d.dedupeKey), [
        'savings_deadline:g2:2026-12-02',
        'semester_deadline:s1:2026-11-30',
      ]);
      expect(drafts.first.message, contains('5 days left'));
      expect(drafts.last.message, contains('4 days left'));
    });
  });
}
