import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/monthly_budget.dart';
import 'package:mybudget_flutter/models/notification_settings.dart';
import 'package:mybudget_flutter/models/recurring_transaction.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/budget_calculator.dart';
import 'package:mybudget_flutter/utils/insights_calculator.dart';
import 'package:mybudget_flutter/utils/projection.dart';
import 'package:mybudget_flutter/utils/reminder_planner.dart';
import 'package:mybudget_flutter/utils/shared_split.dart';

int _n = 0;

TransactionRecord tx(int cents, DateTime date,
    {String type = 'expense', bool essential = true, String name = 'Campus Food and Drinks'}) {
  _n++;
  return TransactionRecord(
    id: 'tx$_n',
    type: type,
    categoryId: name,
    amountCents: cents,
    title: name,
    note: null,
    date: date,
    categoryName: name,
    categoryKey: null,
    categoryIcon: 'more_horiz',
    isEssential: essential,
  );
}

void main() {
  group('Shared expense split', () {
    test('RM800 rent between 4 housemates = RM200 each (requirement example)', () {
      final r = splitEqually(80000, 4)!;
      expect(r.baseShareCents, 20000);
      expect(r.isEven, isTrue);
    });

    test('RM100 / 3: two pay RM33.33, one pays RM33.34, total matches', () {
      final r = splitEqually(10000, 3)!;
      expect(r.baseShareCents, 3333);
      expect(r.extraCentPeople, 1);
      expect(r.higherShareCents, 3334);
      expect(r.baseShareCents * (r.participants - r.extraCentPeople) + r.higherShareCents * r.extraCentPeople,
          10000);
    });

    test('invalid input returns null', () {
      expect(splitEqually(10000, 1), isNull);
      expect(splitEqually(10000, 51), isNull);
      expect(splitEqually(2, 3), isNull); // less than 1 sen each
      expect(splitEqually(3, 3)!.baseShareCents, 1);
    });
  });

  group('Spending projection', () {
    final today = DateTime(2026, 11, 20);

    test('on track: no run-out', () {
      final p = projectSpending(
          spentCents: 20000, remainingCents: 40000, daysElapsed: 10, daysRemaining: 20, today: today);
      expect(p.averageDailyCents, 2000);
      expect(p.projectedSpendCents, 40000);
      expect(p.willRunOut, isFalse);
      expect(p.shortfallCents, 0);
    });

    test('too fast: run-out date, short days and shortfall', () {
      final p = projectSpending(
          spentCents: 30000, remainingCents: 30000, daysElapsed: 10, daysRemaining: 20, today: today);
      expect(p.averageDailyCents, 3000);
      expect(p.willRunOut, isTrue);
      expect(p.runOutDate, DateTime(2026, 11, 30)); // 30000 / 3000 = 10 days
      expect(p.shortDays, 10);
      expect(p.shortfallCents, 30000); // 60000 projected − 30000 left
    });

    test('already out of money', () {
      final p = projectSpending(
          spentCents: 50000, remainingCents: -1000, daysElapsed: 10, daysRemaining: 5, today: today);
      expect(p.willRunOut, isTrue);
      expect(p.runOutDate, today);
      expect(p.shortDays, 5);
    });

    test('no spending yet does not divide by zero', () {
      final p = projectSpending(spentCents: 0, remainingCents: 10000, daysElapsed: 0, daysRemaining: 30, today: today);
      expect(p.averageDailyCents, 0);
      expect(p.willRunOut, isFalse);
    });
  });

  group('Essentials and cut suggestions', () {
    final d = DateTime(2026, 11, 10);
    final txs = [
      tx(6000, d),
      tx(3000, d, essential: false, name: 'Entertainment'),
      tx(1000, d, essential: false, name: 'Travelling Back Home'),
      tx(500, d, essential: false, name: 'Entertainment'),
      tx(9999, d, type: 'income', name: 'PTPTN'),
    ];

    test('essential split', () {
      final s = splitEssentials(txs, DateTime(2026, 11, 1), DateTime(2026, 11, 30));
      expect(s.essentialCents, 6000);
      expect(s.nonEssentialCents, 4500);
      expect(s.essentialPercent, closeTo(57.1, 0.1));
      expect(splitEssentials(const [], DateTime(2026, 11, 1), DateTime(2026, 11, 30)).essentialPercent, 0);
    });

    test('cuts cover the shortfall from the largest non-essential first', () {
      final cuts = suggestCuts(
          transactions: txs, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 30), shortfallCents: 4000);
      expect(cuts.map((c) => c.categoryName), ['Entertainment', 'Travelling Back Home']);
      expect(cuts[0].cutCents, 3500); // all of Entertainment
      expect(cuts[1].cutCents, 500);
    });
  });

  group('Insights detail', () {
    test('average daily spending this month', () {
      final today = DateTime(2026, 11, 10);
      expect(
        averageDailySpending([tx(10000, DateTime(2026, 11, 2)), tx(5000, DateTime(2026, 10, 31))], today),
        1000, // 10000 over 10 days
      );
      expect(averageDailySpending(const [], today), 0);
    });

    test('budget performance', () {
      MonthlyBudget b(String id) =>
          MonthlyBudget(id: id, month: DateTime(2026, 11, 1), categoryId: id, limitCents: 10000);
      final p = budgetPerformance([
        BudgetStatus(b('a'), 5000),
        BudgetStatus(b('b'), 10000), // reached, still within
        BudgetStatus(b('c'), 12000), // exceeded
      ]);
      expect(p.withinLimit, 2);
      expect(p.overLimit, 1);
    });

    test('monthly trend includes empty months', () {
      final trend = monthlyTrend(
        [tx(1000, DateTime(2026, 9, 5)), tx(2000, DateTime(2026, 11, 3)), tx(500, DateTime(2026, 11, 4))],
        DateTime(2026, 9, 1),
        DateTime(2026, 11, 20),
      );
      expect(trend.map((m) => m.month.month), [9, 10, 11]);
      expect(trend.map((m) => m.expenseCents), [1000, 0, 2500]);
    });
  });

  group('Reminder planner', () {
    final now = DateTime(2026, 11, 29, 22, 0); // 10 pm

    test('daily reminder moves to tomorrow if the time has passed', () {
      final plan = planReminders(
          now: now, settings: const NotificationSettings(), recurring: const [], goals: const []);
      expect(plan.single.id, dailyReminderId);
      expect(plan.single.when, DateTime(2026, 11, 30, 21, 0));
      expect(plan.single.repeatsDaily, isTrue);
    });

    test('nothing when notifications are off; no daily when daily is off', () {
      expect(
          planReminders(
              now: now,
              settings: const NotificationSettings(enabled: false),
              recurring: const [],
              goals: const []),
          isEmpty);
      expect(
          planReminders(
              now: now,
              settings: const NotificationSettings(dailyReminderEnabled: false),
              recurring: const [],
              goals: const []),
          isEmpty);
    });

    test('recurring, savings and semester reminders', () {
      final plan = planReminders(
        now: now,
        settings: const NotificationSettings(dailyReminderEnabled: false),
        recurring: [
          RecurringTransaction(
            id: 'r1',
            type: 'expense',
            categoryId: 'c',
            amountCents: 20000,
            title: 'House rent',
            frequency: RecurringFrequency.monthly,
            startDate: DateTime(2026, 11, 1),
            nextDueDate: DateTime(2026, 12, 1),
          ),
          RecurringTransaction(
            id: 'r2',
            type: 'expense',
            categoryId: 'c',
            amountCents: 3500,
            title: 'Paused plan',
            frequency: RecurringFrequency.monthly,
            startDate: DateTime(2026, 11, 1),
            nextDueDate: DateTime(2026, 12, 1),
            isActive: false,
          ),
        ],
        goals: [
          SavingsGoal(
            id: 'g1',
            name: 'New Laptop',
            templateKey: null,
            targetCents: 300000,
            targetDate: DateTime(2026, 12, 10),
            isCompleted: false,
            savedCents: 50000,
          ),
        ],
        semesterPlan: SemesterPlan(
          id: 's1',
          name: 'Semester 5',
          startDate: DateTime(2026, 9, 1),
          endDate: DateTime(2027, 1, 31),
        ),
      );
      expect(plan.map((r) => r.when), [
        DateTime(2026, 11, 30, 8), // day before rent
        DateTime(2026, 12, 9, 9), // day before laptop target
        DateTime(2027, 1, 24, 9), // 7 days before semester end
      ]);
      expect(plan.first.title, 'Tomorrow: House rent');
      expect(plan.map((r) => r.id).toSet().length, 3); // unique ids
    });

    test('stable ids are repeatable and in range', () {
      expect(stableId('recurring:r1:x'), stableId('recurring:r1:x'));
      expect(stableId('recurring:r1:x'), isNot(stableId('recurring:r2:x')));
      expect(stableId('abc'), inInclusiveRange(1000, 1000999));
    });

    test('settings parse database time', () {
      expect(NotificationSettings.parseTime('21:00:00'), 1260);
      expect(NotificationSettings.parseTime('07:05'), 425);
      expect(const NotificationSettings(dailyReminderMinutes: 1260).timeLabel, '9:00 PM');
      expect(const NotificationSettings(dailyReminderMinutes: 0).timeLabel, '12:00 AM');
      expect(const NotificationSettings(dailyReminderMinutes: 1260).toMap()['daily_reminder_time'], '21:00');
    });
  });
}
