import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/report_calculator.dart';
import 'package:mybudget_flutter/utils/spending_series.dart';
import 'package:mybudget_flutter/widgets/dashboard/semester_plan_hero_card.dart';

// 04/12/2026: "Your plan" is the main Home card and semester spending can be
// viewed by day or by week, compared with the planned amount.

var _id = 0;
TransactionRecord tx(int cents, DateTime date, {String key = 'food', String type = 'expense'}) {
  _id++;
  return TransactionRecord(
    id: 'd$_id',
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

final plan = SemesterPlan(
  name: 'Sem 7',
  startDate: DateTime(2026, 12, 3),
  endDate: DateTime(2027, 4, 1), // 120 days
  tuitionCents: 135000,
  accommodationCents: 55000,
);

final txs = [
  tx(1300, DateTime(2026, 12, 3)),
  tx(500, DateTime(2026, 12, 4)),
  tx(12000, DateTime(2026, 12, 10)),
  tx(135000, DateTime(2026, 12, 3), key: 'tuition_fees'),
  tx(50000, DateTime(2026, 12, 5), type: 'income', key: 'part_time'),
];

SpendingSeries series(SpendingPeriod period, DateTime today) => buildSpendingSeries(
      transactions: txs,
      start: plan.startDate,
      end: plan.endDate,
      today: today,
      plannedDailyCents: 1500,
      period: period,
      excludeCategoryKeys: plan.commitmentCategoryKeys,
    );

void main() {
  test('daily expenses skip income and fixed-cost categories', () {
    final d = dailyExpensesBetween(txs, DateTime(2026, 12, 3), DateTime(2026, 12, 6),
        excludeCategoryKeys: const {'tuition_fees'});
    expect(d.length, 4);
    expect(d.map((x) => x.cents), [1300, 500, 0, 0]);
    expect(d.first.day, DateTime(2026, 12, 3));
    expect(dailyExpensesBetween(txs, DateTime(2026, 12, 6), DateTime(2026, 12, 3)), isEmpty);
  });

  test('week view shows every week of the semester, later weeks are 0', () {
    final s = series(SpendingPeriod.week, DateTime(2026, 12, 10));
    expect(s.values.length, 18); // 120 days → 17 full weeks + 1 day
    expect(s.values.take(3), [1800, 12000, 0]);
    expect(s.currentIndex, 1);
    expect(s.elapsedCount, 2);
    expect(s.plannedCents, 10500); // RM15 × 7
    expect(s.highestIndex, 1);
    expect(s.averageCents, 6900);
    expect(s.overPlanCount, 1);
  });

  test('day view runs from the start up to today', () {
    final s = series(SpendingPeriod.day, DateTime(2026, 12, 10));
    expect(s.values.length, 8);
    expect(s.values.first, 1300);
    expect(s.values.last, 12000);
    expect(s.currentIndex, 7);
    expect(s.plannedCents, 1500);
    expect(s.averageCents, 13800 ~/ 8);
    expect(s.overPlanCount, 1); // only 10 Dec is above RM15
    expect(s.highestIndex, 7);
  });

  test('before the semester starts there is nothing to compare', () {
    final w = series(SpendingPeriod.week, DateTime(2026, 12, 1));
    expect(w.currentIndex, isNull);
    expect(w.elapsedCount, 0);
    expect(w.highestIndex, isNull);
    expect(w.averageCents, 0);
    expect(series(SpendingPeriod.day, DateTime(2026, 12, 1)).isEmpty, isTrue);
  });

  test('after the semester ends the last bar is the current one', () {
    final w = series(SpendingPeriod.week, DateTime(2027, 4, 10));
    expect(w.currentIndex, 17);
    final d = series(SpendingPeriod.day, DateTime(2027, 4, 10));
    expect(d.values.length, 120);
  });

  test('hero card day progress text', () {
    SemesterSummary on(DateTime day) => calculateSemester(plan: plan, transactions: const [], today: day);
    expect(SemesterPlanHeroCard.dayProgressText(on(DateTime(2026, 12, 10)), plan.startDate), 'Day 8 of 120');
    expect(SemesterPlanHeroCard.dayProgressText(on(DateTime(2027, 4, 1)), plan.startDate), 'Day 120 of 120');
    expect(
      SemesterPlanHeroCard.dayProgressText(on(DateTime(2026, 12, 1)), plan.startDate, today: DateTime(2026, 12, 1)),
      'Starts in 2 days',
    );
    expect(
      SemesterPlanHeroCard.dayProgressText(on(DateTime(2026, 12, 2)), plan.startDate, today: DateTime(2026, 12, 2)),
      'Starts tomorrow',
    );
  });
}
