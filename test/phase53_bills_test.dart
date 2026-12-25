import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/auto_budget.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/validators.dart';

// 03/12/2026: the semester plan has no money section (money comes from
// the allowance record), fixed costs are required and monthly bills exist.

var _id = 0;
TransactionRecord tx(int cents, DateTime date, String key, {String type = 'expense'}) {
  _id++;
  return TransactionRecord(
    id: 'b$_id',
    type: type,
    categoryId: 'c',
    amountCents: cents,
    title: key,
    note: null,
    date: date,
    categoryName: key,
    categoryKey: key,
    categoryIcon: 'more_horiz',
    isEssential: true,
  );
}

// The developer's example: 3 Dec 2026 – 2 Apr 2027 (121 days), tuition
// RM1,350, hostel RM550.
SemesterPlan plan({int internet = 0, int utilities = 0, int phone = 0, int other = 0}) => SemesterPlan(
      name: 'Sem 7',
      startDate: DateTime(2026, 12, 3),
      endDate: DateTime(2027, 4, 1), // 120 days
      tuitionCents: 135000,
      accommodationCents: 55000,
      internetMonthlyCents: internet,
      utilitiesMonthlyCents: utilities,
      phoneMonthlyCents: phone,
      otherMonthlyCents: other,
    );

final ptptnAllowance = AllowancePeriod(
  source: 'ptptn',
  amountCents: 335000,
  receivedDate: DateTime(2026, 12, 3),
  nextAllowanceDate: DateTime(2027, 4, 3), // 4 months
);

void main() {
  test('monthly bills are multiplied by the semester length', () {
    final p = plan(internet: 5000, utilities: 8000, phone: 3500, other: 2000);
    expect(p.totalDays, 120);
    expect(p.monthlyBillsCents, 18500);
    expect(p.billsForSemesterCents, 74000); // RM185 × 120 ÷ 30
    expect(p.hasPlanFunds, isFalse);
  });

  test('bill categories are excluded from spending only when the bill is entered', () {
    expect(plan().commitmentCategoryKeys, {'tuition_fees', 'hostel_fees'});
    expect(plan(internet: 5000).commitmentCategoryKeys, contains('internet_data'));
    expect(plan(phone: 3000).commitmentCategoryKeys, contains('internet_data'));
    expect(plan(utilities: 8000).commitmentCategoryKeys, contains('utilities'));
  });

  test('semester: PTPTN allowance − fixed costs − bills', () {
    final s = calculateSemester(
      plan: plan(internet: 5000),
      transactions: [
        tx(5000, DateTime(2026, 12, 5), 'internet_data'), // already a bill: not counted again
        tx(3000, DateTime(2026, 12, 5), 'campus_food'),
      ],
      today: DateTime(2026, 12, 10),
      allowanceMonthlyCents: 83750, // RM3,350 ÷ 4 months
      hasAllowanceRecord: true,
    );
    expect(s.allowanceFundsCents, 335000); // 83750 × 120 ÷ 30
    expect(s.commitmentsCents, 135000 + 55000 + 20000);
    expect(s.spendableCents, 335000 - 210000);
    expect(s.spentCents, 3000);
  });

  test('automatic budget takes monthly bills off each month', () {
    final noBills = calculateAutoBudget(
      allowance: ptptnAllowance,
      plan: plan(),
      goals: const [],
      transactions: const [],
      today: DateTime(2026, 12, 10),
      savingsTargetCents: 0,
    )!;
    final withBills = calculateAutoBudget(
      allowance: ptptnAllowance,
      plan: plan(internet: 5000, utilities: 8000),
      goals: const [],
      transactions: const [],
      today: DateTime(2026, 12, 10),
      savingsTargetCents: 0,
    )!;
    expect(noBills.semesterMonthlyCents, -(190000 * 30 ~/ 120)); // fees spread per month
    expect(withBills.semesterMonthlyCents, noBills.semesterMonthlyCents - 13000);
  });

  test('PTPTN income records count as extra income only for plans without their own money', () {
    expect(excludedIncomeKeys(plan: plan(), hasAllowanceRecord: true), isEmpty);
    final old = SemesterPlan(
      name: 'Old',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 3, 30),
      ptptnScholarshipCents: 300000,
    );
    expect(excludedIncomeKeys(plan: old, hasAllowanceRecord: true), containsAll(['ptptn', 'scholarship']));
  });

  test('required fixed costs accept 0 but not an empty field', () {
    expect(Validators.amount('0', allowZero: true), isNull);
    expect(Validators.amount('', allowZero: true), isNotNull);
    expect(Validators.amount('0'), isNotNull); // normal required amount still needs > 0
  });
}
