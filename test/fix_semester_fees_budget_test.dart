import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/monthly_budget.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/budget_calculator.dart';

// 24/12/2026: tuition and college/hostel fees are paid once a semester. The
// automatic budget already spreads them over the months, so paying them must
// not count again against the overall monthly budget.

int _n = 0;

TransactionRecord expense(int cents, DateTime date, String key) {
  _n++;
  return TransactionRecord(
    id: 'tx$_n',
    type: 'expense',
    categoryId: 'cat-$key',
    amountCents: cents,
    title: key,
    note: null,
    date: date,
    categoryName: key,
    categoryKey: key,
    categoryIcon: 'more_horiz',
    isEssential: true,
    source: 'manual',
    recurringId: null,
  );
}

final overall = MonthlyBudget(
  id: 'b-overall',
  month: DateTime(2026, 12, 1),
  categoryId: null,
  limitCents: 30400,
  categoryName: null,
);

final plan = SemesterPlan(
  name: 'Sem 2',
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2027, 4, 15),
  tuitionCents: 110000,
  accommodationCents: 58000,
);

final december = [
  expense(110000, DateTime(2026, 12, 2), 'tuition_fees'),
  expense(58000, DateTime(2026, 12, 2), 'hostel_fees'),
  expense(2500, DateTime(2026, 12, 3), 'campus_food'),
];

void main() {
  test('fees in the semester plan do not count against the overall budget', () {
    final statuses = calculateBudgetStatuses(
      budgets: [overall],
      transactions: december,
      month: DateTime(2026, 12, 20),
      excludeFromOverall: overallBudgetExcludedKeys(plan, DateTime(2026, 12, 20)),
    );
    expect(statuses.single.spentCents, 2500); // only the food
    expect(statuses.single.level, BudgetLevel.ok);
  });

  test('without a semester plan every expense still counts', () {
    final statuses = calculateBudgetStatuses(
      budgets: [overall],
      transactions: december,
      month: DateTime(2026, 12, 20),
      excludeFromOverall: overallBudgetExcludedKeys(null, DateTime(2026, 12, 20)),
    );
    expect(statuses.single.spentCents, 170500);
    expect(statuses.single.level, BudgetLevel.exceeded);
  });

  test('a month outside the plan counts fees normally', () {
    expect(overallBudgetExcludedKeys(plan, DateTime(2027, 6, 10)), isEmpty);
    expect(overallBudgetExcludedKeys(plan, DateTime(2027, 4, 1)), contains('tuition_fees'));
  });

  test('a category budget on fees still counts its own category', () {
    final feeBudget = MonthlyBudget(
      id: 'b-fee',
      month: DateTime(2026, 12, 1),
      categoryId: 'cat-tuition_fees',
      limitCents: 110000,
      categoryName: 'Tuition',
    );
    final statuses = calculateBudgetStatuses(
      budgets: [overall, feeBudget],
      transactions: december,
      month: DateTime(2026, 12, 20),
      excludeFromOverall: overallBudgetExcludedKeys(plan, DateTime(2026, 12, 20)),
    );
    expect(statuses.last.spentCents, 110000);
  });
}
