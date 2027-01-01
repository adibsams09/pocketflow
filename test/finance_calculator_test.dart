import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';

int _id = 0;

TransactionRecord tx(
  int cents,
  DateTime date, {
  String type = 'expense',
  String? key = 'campus_food',
  String name = 'Campus Food and Drinks',
  bool essential = true,
}) {
  _id++;
  return TransactionRecord(
    id: 't$_id',
    type: type,
    categoryId: 'c',
    amountCents: cents,
    title: 'test',
    note: null,
    date: date,
    categoryName: name,
    categoryKey: key,
    categoryIcon: 'more_horiz',
    isEssential: essential,
  );
}

void main() {
  group('Semester planner', () {
    // Example from the FYP requirements:
    // RM3,000 − RM500 − RM400 − RM300 = RM1,800; 120 days -> RM15/day
    final plan = SemesterPlan(
      name: 'Semester 1',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 4, 30), // 1 Jan – 30 Apr = 120 days
      allowanceCents: 300000,
      tuitionCents: 50000,
      accommodationCents: 40000,
      emergencySavingsCents: 30000,
    );

    test('matches the requirement example (RM1,800, RM15 per day)', () {
      final s = calculateSemester(plan: plan, transactions: const [], today: DateTime(2025, 12, 20));
      expect(s.spendableCents, 180000);
      expect(s.totalDays, 120);
      expect(s.plannedDailyCents, 1500);
      expect(s.status, SemesterStatus.notStarted);
      expect(s.daysRemaining, 120);
      expect(s.dailyLimitCents, 1500);
    });

    test('counts spending and excludes tuition/hostel fees (no double counting)', () {
      final s = calculateSemester(
        plan: plan,
        transactions: [
          tx(30000, DateTime(2026, 1, 10)),
          tx(50000, DateTime(2026, 1, 5), key: 'tuition_fees', name: 'Tuition Fees'),
          tx(40000, DateTime(2026, 1, 6), key: 'hostel_fees', name: 'College or Hostel Fees'),
          tx(9999, DateTime(2025, 12, 31)), // before the semester
          tx(5000, DateTime(2026, 1, 12), type: 'income', key: 'ptptn', name: 'PTPTN'),
        ],
        today: DateTime(2026, 1, 31),
      );
      expect(s.spentCents, 30000);
      expect(s.remainingCents, 150000);
      expect(s.status, SemesterStatus.ongoing);
      expect(s.daysRemaining, 90); // 31 Jan – 30 Apr inclusive
      expect(s.dailyLimitCents, 1666); // 150000 / 90 rounded down
    });

    test('after the semester ends there are no days left and no daily limit', () {
      final s = calculateSemester(plan: plan, transactions: const [], today: DateTime(2026, 5, 10));
      expect(s.status, SemesterStatus.ended);
      expect(s.daysRemaining, 0);
      expect(s.dailyLimitCents, 0);
      expect(s.elapsedFraction, 1.0);
    });

    test('commitments larger than funds give a negative spendable amount', () {
      final tight = SemesterPlan(
        name: 'S',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 31),
        allowanceCents: 10000,
        tuitionCents: 20000,
      );
      final s = calculateSemester(plan: tight, transactions: const [], today: DateTime(2026, 1, 10));
      expect(s.spendableCents, -10000);
      expect(s.dailyLimitCents, 0);
      expect(s.plannedDailyCents, 0);
    });
  });

  group('Allowance tracker', () {
    final period = AllowancePeriod(
      source: 'family_allowance',
      amountCents: 80000,
      receivedDate: DateTime(2026, 11, 1),
      nextAllowanceDate: DateTime(2026, 12, 1),
      commitmentsCents: 10000,
      reservedSavingsCents: 10000,
    );

    test('requirement example: RM600 left, 30 days -> RM20 per day', () {
      final s = calculateAllowance(period: period, transactions: const [], today: DateTime(2026, 11, 1));
      expect(s.spendableCents, 60000);
      expect(s.daysRemaining, 30);
      expect(s.dailyLimitCents, 2000);
      expect(s.plannedDailyCents, 2000);
      expect(s.usagePercent, 0);
    });

    test('spending reduces the balance and daily limit', () {
      final s = calculateAllowance(
        period: period,
        transactions: [
          tx(15000, DateTime(2026, 11, 5)),
          tx(5000, DateTime(2026, 10, 30)), // before this allowance
          tx(3000, DateTime(2026, 11, 20)), // after "today"
        ],
        today: DateTime(2026, 11, 11),
      );
      expect(s.spentCents, 15000);
      expect(s.remainingCents, 45000);
      expect(s.usagePercent, 25);
      expect(s.daysRemaining, 20);
      expect(s.dailyLimitCents, 2250);
    });

    test('overspending gives negative balance, usage above 100%, no daily limit', () {
      final s = calculateAllowance(
        period: period,
        transactions: [tx(70000, DateTime(2026, 11, 3))],
        today: DateTime(2026, 11, 10),
      );
      expect(s.remainingCents, -10000);
      expect(s.usagePercent, closeTo(116.67, 0.01));
      expect(s.dailyLimitCents, 0);
    });

    test('an overdue allowance date has zero days remaining', () {
      final s = calculateAllowance(period: period, transactions: const [], today: DateTime(2026, 12, 3));
      expect(s.isOverdue, isTrue);
      expect(s.daysRemaining, 0);
      expect(s.dailyLimitCents, 60000); // what is left is shown as one day
    });

    test('extra income in the period increases the balance (linked income not double counted)', () {
      final linked = AllowancePeriod(
        source: 'family_allowance',
        amountCents: 80000,
        receivedDate: DateTime(2026, 11, 1),
        nextAllowanceDate: DateTime(2026, 12, 1),
        commitmentsCents: 10000,
        reservedSavingsCents: 10000,
        incomeTransactionId: 'allowance-income',
      );
      final allowanceIncome = TransactionRecord(
        id: 'allowance-income',
        type: 'income',
        categoryId: 'c',
        amountCents: 80000,
        title: 'Family Allowance',
        note: null,
        date: DateTime(2026, 11, 1),
        categoryName: 'Family Allowance',
        categoryKey: 'family_allowance',
        categoryIcon: 'family_restroom',
        isEssential: false,
      );
      final s = calculateAllowance(
        period: linked,
        transactions: [
          allowanceIncome, // linked to the allowance -> ignored
          tx(15000, DateTime(2026, 11, 8), type: 'income', key: 'part_time_job', name: 'Part-Time Job'),
          tx(5000, DateTime(2026, 11, 9), type: 'income', key: 'family_allowance', name: 'Family Allowance'),
          tx(9999, DateTime(2026, 10, 25), type: 'income', key: 'part_time_job', name: 'Part-Time Job'), // before
          tx(30000, DateTime(2026, 11, 10)), // expense
        ],
        today: DateTime(2026, 11, 11),
      );
      expect(s.spendableCents, 60000);
      expect(s.extraIncomeCents, 20000);
      expect(s.availableCents, 80000);
      expect(s.spentCents, 30000);
      expect(s.remainingCents, 50000);
      expect(s.usagePercent, 37.5);
      expect(s.dailyLimitCents, 2500); // 50000 / 20 days
      expect(s.plannedDailyCents, 2000); // baseline unchanged
    });

    test('zero spendable allowance does not divide by zero', () {
      final zero = AllowancePeriod(
        source: 'other',
        amountCents: 10000,
        receivedDate: DateTime(2026, 11, 1),
        nextAllowanceDate: DateTime(2026, 11, 1), // same day
        commitmentsCents: 10000,
      );
      final s = calculateAllowance(period: zero, transactions: const [], today: DateTime(2026, 11, 1));
      expect(s.totalDays, 1);
      expect(s.spendableCents, 0);
      expect(s.usagePercent, 0);
      expect(s.plannedDailyCents, 0);
    });
  });

  group('Survival mode', () {
    test('levels follow the approved thresholds (85% and 50%)', () {
      SurvivalLevel level(int daily, int planned, {int remaining = 1000, int days = 10}) =>
          assessSurvival(
            remainingCents: remaining,
            dailyLimitCents: daily,
            plannedDailyCents: planned,
            daysRemaining: days,
          ).level;

      expect(level(2000, 2000), SurvivalLevel.healthy);
      expect(level(1700, 2000), SurvivalLevel.healthy); // exactly 85%
      expect(level(1699, 2000), SurvivalLevel.caution);
      expect(level(1000, 2000), SurvivalLevel.caution); // exactly 50%
      expect(level(999, 2000), SurvivalLevel.survival);
      expect(level(0, 2000, remaining: 0), SurvivalLevel.critical);
      expect(level(0, 2000, remaining: -500), SurvivalLevel.critical);
      expect(level(500, 0), SurvivalLevel.healthy); // no plan baseline
      expect(level(500, 2000, days: 0), SurvivalLevel.healthy); // period over
    });

    test('uses the semester when it needs more care than the allowance', () {
      SurvivalAssessment check(int daily, int planned, {int remaining = 1000}) => assessSurvival(
            remainingCents: remaining,
            dailyLimitCents: daily,
            plannedDailyCents: planned,
            daysRemaining: 10,
          );
      final healthy = check(2000, 2000);
      final caution = check(1500, 2000);
      final survival = check(500, 2000);
      final critical = check(0, 2000, remaining: 0);

      expect(semesterNeedsMoreCare(healthy, caution), isTrue);
      expect(semesterNeedsMoreCare(caution, survival), isTrue);
      expect(semesterNeedsMoreCare(survival, critical), isTrue);
      expect(semesterNeedsMoreCare(survival, caution), isFalse);
      expect(semesterNeedsMoreCare(critical, healthy), isFalse);
      // Same level: both healthy keeps the allowance; otherwise the lower limit.
      expect(semesterNeedsMoreCare(healthy, check(100, 100)), isFalse);
      expect(semesterNeedsMoreCare(caution, check(700, 1000)), isTrue);
      expect(semesterNeedsMoreCare(check(700, 1000), caution), isFalse);
    });

    test('allowance only at caution, but the semester is in Survival Mode', () {
      // PTPTN RM3,000 from 24 Dec to 4 May, with RM1,034 spent; the semester
      // also sets aside RM1,800 for fees and savings.
      final today = DateTime(2027, 1, 1);
      final spending = [tx(103400, DateTime(2027, 1, 1))];
      final period = AllowancePeriod(
        source: 'ptptn',
        amountCents: 300000,
        receivedDate: DateTime(2026, 12, 24),
        nextAllowanceDate: DateTime(2027, 5, 4),
        commitmentsCents: 0,
        reservedSavingsCents: 0,
      );
      final a = calculateAllowance(period: period, transactions: spending, today: today);
      final s = calculateSemester(
        plan: SemesterPlan(
          name: 'Semester 2',
          startDate: DateTime(2026, 12, 24),
          endDate: DateTime(2027, 5, 4),
          tuitionCents: 150000,
          emergencySavingsCents: 30000,
        ),
        transactions: spending,
        today: today,
        allowanceMonthlyCents: 68702,
        hasAllowanceRecord: true,
      );
      final allowanceCheck = assessSurvival(
        remainingCents: a.remainingCents,
        dailyLimitCents: a.dailyLimitCents,
        plannedDailyCents: a.plannedDailyCents,
        daysRemaining: a.daysRemaining,
      );
      final semesterCheck = assessSurvival(
        remainingCents: s.remainingCents,
        dailyLimitCents: s.dailyLimitCents,
        plannedDailyCents: s.plannedDailyCents,
        daysRemaining: s.daysRemaining,
      );
      expect(a.daysRemaining, 123);
      expect(s.daysRemaining, 124);
      expect(allowanceCheck.level, SurvivalLevel.caution);
      expect(semesterCheck.level, SurvivalLevel.survival);
      expect(semesterNeedsMoreCare(allowanceCheck, semesterCheck), isTrue);
    });

    test('top non-essential category is found', () {
      final top = topNonEssentialCategory(
        transactions: [
          tx(5000, DateTime(2026, 11, 2), key: 'entertainment', name: 'Entertainment', essential: false),
          tx(2000, DateTime(2026, 11, 3), key: 'travel_home', name: 'Travelling Back Home', essential: false),
          tx(9000, DateTime(2026, 11, 3)), // essential
        ],
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      );
      expect(top?.name, 'Entertainment');
      expect(top?.cents, 5000);
    });
  });

  group('Spending insights', () {
    final now = DateTime(2026, 11, 15);

    test('groups categories into student spending groups', () {
      final groups = groupSpending([
        tx(6000, now),
        tx(2000, now, key: 'groceries', name: 'Groceries'),
        tx(2000, now, key: 'transportation', name: 'Transportation'),
        tx(1000, now, key: null, name: 'My custom'),
        tx(9999, now, type: 'income', key: 'ptptn', name: 'PTPTN'),
      ]);
      expect(groups.first.group.key, 'food');
      expect(groups.first.cents, 8000);
      expect(groups.first.percent, closeTo(72.7, 0.1));
      expect(groups.map((g) => g.group.key), containsAll(<String>['transport', 'others']));
    });

    test('no insight with fewer than 3 expenses', () {
      expect(buildSpendingInsight(thisMonth: [tx(1000, now), tx(1000, now)], lastMonth: const []), isNull);
    });

    test('insight compares with last month only when it has enough data', () {
      final thisMonth = [tx(4000, now), tx(4000, now), tx(4000, now)];
      final last = DateTime(2026, 10, 10);
      final lastMonth = [tx(5000, last), tx(5000, last), tx(2000, last, key: 'entertainment', name: 'Entertainment')];

      final text = buildSpendingInsight(thisMonth: thisMonth, lastMonth: lastMonth)!;
      expect(text, contains('Food is your biggest spending this month (100%)'));
      expect(text, contains('20% more than last month')); // 12000 vs 10000

      final noCompare = buildSpendingInsight(thisMonth: thisMonth, lastMonth: [tx(5000, last)])!;
      expect(noCompare, isNot(contains('last month')));
    });

    test('totalsBetween separates income and expenses', () {
      final t = totalsBetween([
        tx(1000, now),
        tx(500, now),
        tx(80000, now, type: 'income', key: 'ptptn', name: 'PTPTN'),
        tx(700, DateTime(2026, 10, 31)),
      ], DateTime(2026, 11, 1), DateTime(2026, 11, 30));
      expect(t.incomeCents, 80000);
      expect(t.expenseCents, 1500);
      expect(t.expenseCount, 2);
      expect(t.netCents, 78500);
    });
  });
}
