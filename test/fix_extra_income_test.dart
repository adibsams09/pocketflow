import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/auto_budget.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';

// Fix 03/12/2026: the semester and the automatic budget follow allowance
// edits and extra income.

var _id = 0;
TransactionRecord tx(int cents, DateTime date, String key, {String type = 'income', String? id}) {
  _id++;
  return TransactionRecord(
    id: id ?? 'x$_id',
    type: type,
    categoryId: 'c',
    amountCents: cents,
    title: key,
    note: null,
    date: date,
    categoryName: key,
    categoryKey: key,
    categoryIcon: 'more_horiz',
    isEssential: type == 'expense',
  );
}

final plan = SemesterPlan(
  name: 'Sem',
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2027, 3, 30), // 120 days
  ptptnScholarshipCents: 200000,
  tuitionCents: 50000,
);

AllowancePeriod allowance(int cents, {String? incomeId}) => AllowancePeriod(
      source: 'family_allowance',
      amountCents: cents,
      receivedDate: DateTime(2026, 12, 1),
      nextAllowanceDate: DateTime(2027, 1, 1),
      incomeTransactionId: incomeId,
    );

void main() {
  final today = DateTime(2026, 12, 10);

  group('Extra income', () {
    test('counts part-time income but not allowance-tracker, PTPTN or scholarship records', () {
      final txs = [
        tx(30000, DateTime(2026, 12, 5), 'part_time_job'),
        tx(80000, DateTime(2026, 12, 1), 'family_allowance', id: 'allowance-income'),
        tx(200000, DateTime(2026, 12, 2), 'ptptn'),
        tx(10000, DateTime(2026, 12, 3), 'scholarship'),
        tx(5000, DateTime(2026, 12, 4), 'campus_food', type: 'expense'),
        tx(7000, DateTime(2026, 11, 30), 'part_time_job'), // before the range
      ];
      expect(
        extraIncomeBetween(txs, DateTime(2026, 12, 1), today, allowanceIncomeIds: {'allowance-income'}),
        30000,
      );
    });

    test('family allowance records are left out when the plan has its own allowance', () {
      final withAllowance = SemesterPlan(
        name: 'S',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2027, 3, 30),
        allowanceCents: 300000,
      );
      expect(excludedIncomeKeys(plan: withAllowance, hasAllowanceRecord: false), contains('family_allowance'));
      expect(excludedIncomeKeys(plan: withAllowance, hasAllowanceRecord: true), isNot(contains('family_allowance')));
    });
  });

  group('Semester follows the allowance record and extra income', () {
    test('without an allowance record only the plan is used (as before)', () {
      final s = calculateSemester(plan: plan, transactions: const [], today: today);
      expect(s.spendableCents, 150000);
      expect(s.allowanceFromRecord, isFalse);
    });

    test('the allowance record is spread over the semester', () {
      final s = calculateSemester(
        plan: plan,
        transactions: const [],
        today: today,
        allowanceMonthlyCents: 80000,
        hasAllowanceRecord: true,
      );
      expect(s.allowanceFundsCents, 320000); // RM800 × 120 days ÷ 30
      expect(s.spendableCents, 470000);
      // Editing the allowance to RM900 changes the semester too.
      final edited = calculateSemester(
        plan: plan,
        transactions: const [],
        today: today,
        allowanceMonthlyCents: 90000,
        hasAllowanceRecord: true,
      );
      expect(edited.spendableCents, 510000);
    });

    test('extra income in the semester raises spendable and the daily limit', () {
      final before = calculateSemester(plan: plan, transactions: const [], today: today);
      final after = calculateSemester(
        plan: plan,
        transactions: [tx(30000, DateTime(2026, 12, 5), 'part_time_job')],
        today: today,
      );
      expect(after.extraIncomeCents, 30000);
      expect(after.spendableCents, before.spendableCents + 30000);
      expect(after.dailyLimitCents, greaterThan(before.dailyLimitCents));
    });
  });

  group('Automatic budget follows extra income', () {
    test('extra income this month is added to this month\'s money', () {
      final r = calculateAutoBudget(
        allowance: allowance(80000, incomeId: 'allowance-income'),
        plan: null,
        goals: const [],
        transactions: [
          tx(80000, DateTime(2026, 12, 1), 'family_allowance', id: 'allowance-income'),
          tx(30000, DateTime(2026, 12, 5), 'part_time_job'),
        ],
        today: today,
        savingsTargetCents: 0,
        allowanceIncomeIds: {'allowance-income'},
      )!;
      expect(r.extraIncomeCents, 30000);
      expect(r.moneyMonthlyCents, 110000);
      expect(r.spendableCents, 110000);
    });

    test('a projection counts each past month\'s own extra income', () {
      final sem = SemesterPlan(name: 'S', startDate: DateTime(2026, 11, 1), endDate: DateTime(2027, 2, 28));
      final p = projectSemesterSavings(
        plan: sem,
        moneyMonthlyCents: 80000,
        targetCents: 5000,
        transactions: [
          tx(20000, DateTime(2026, 11, 15), 'part_time_job'),
          tx(90000, DateTime(2026, 11, 20), 'campus_food', type: 'expense'),
        ],
        today: today,
      )!;
      expect(p.pastMonths.single.savedCents, 10000); // 800 + 200 − 900
    });
  });
}
