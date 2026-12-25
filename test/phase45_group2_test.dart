import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/report_calculator.dart';

int _n = 0;

TransactionRecord tx(int cents, DateTime date,
    {String type = 'expense', String categoryId = 'food', String name = 'Food', String? key}) {
  _n++;
  return TransactionRecord(
    id: 't$_n',
    type: type,
    categoryId: categoryId,
    amountCents: cents,
    title: name,
    note: null,
    date: date,
    categoryName: name,
    categoryKey: key,
    categoryIcon: 'restaurant',
    isEssential: true,
  );
}

void main() {
  test('category totals, largest first, only the chosen type and range', () {
    final r = categoryTotals(
      [
        tx(3000, DateTime(2026, 11, 2)),
        tx(1000, DateTime(2026, 11, 3), categoryId: 'bus', name: 'Transport'),
        tx(1000, DateTime(2026, 11, 4)),
        tx(9999, DateTime(2026, 11, 4), type: 'income', categoryId: 'ptptn', name: 'PTPTN'),
        tx(5000, DateTime(2026, 10, 31)),
      ],
      type: 'expense',
      from: DateTime(2026, 11, 1),
      to: DateTime(2026, 11, 30),
    );
    expect(r.map((c) => c.name), ['Food', 'Transport']);
    expect(r.first.cents, 4000);
    expect(r.first.percent, 80);
    expect(categoryTotals(const [], type: 'expense', from: DateTime(2026), to: DateTime(2027)), isEmpty);
  });

  test('daily expenses fill every day up to today', () {
    final d = dailyExpenses(
      [tx(500, DateTime(2026, 11, 2)), tx(700, DateTime(2026, 11, 2)), tx(300, DateTime(2026, 11, 5))],
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 5),
    );
    expect(d.length, 5);
    expect(d.map((x) => x.cents), [0, 1200, 0, 0, 300]);
    // A past month shows all its days.
    expect(dailyExpenses(const [], DateTime(2026, 2, 1), DateTime(2026, 11, 5)).length, 28);
    // A future month has nothing yet.
    expect(dailyExpenses(const [], DateTime(2026, 12, 1), DateTime(2026, 11, 5)), isEmpty);
  });

  test('six-month flows include empty months, oldest first', () {
    final f = monthlyFlows(
      [
        tx(80000, DateTime(2026, 11, 1), type: 'income'),
        tx(30000, DateTime(2026, 11, 10)),
        tx(20000, DateTime(2026, 9, 10)),
      ],
      DateTime(2026, 11, 20),
    );
    expect(f.length, 6);
    expect(f.first.month, DateTime(2026, 6, 1));
    expect(f.last.incomeCents, 80000);
    expect(f.last.netCents, 50000);
    expect(f[3].expenseCents, 20000); // September
    expect(f[4].expenseCents, 0); // October
  });

  test('weekly semester spending, fixed costs excluded', () {
    final w = weeklyExpenses(
      [
        tx(1000, DateTime(2026, 9, 1)),
        tx(2000, DateTime(2026, 9, 7)),
        tx(500, DateTime(2026, 9, 8)),
        tx(50000, DateTime(2026, 9, 2), key: 'tuition_fees'),
      ],
      DateTime(2026, 9, 1),
      DateTime(2026, 9, 15),
      excludeCategoryKeys: const {'tuition_fees'},
    );
    expect(w.length, 3); // 1–7, 8–14, 15
    expect(w.map((x) => x.cents), [3000, 500, 0]);
    expect(w[1].weekStart, DateTime(2026, 9, 8));
  });

  test('weekly saving needed rounds up', () {
    final today = DateTime(2026, 11, 30);
    expect(weeklySavingNeeded(remainingCents: 100000, targetDate: DateTime(2026, 12, 28), today: today), 25000);
    expect(weeklySavingNeeded(remainingCents: 10000, targetDate: DateTime(2026, 12, 21), today: today), 3334);
    expect(weeklySavingNeeded(remainingCents: 10000, targetDate: null, today: today), isNull);
    expect(weeklySavingNeeded(remainingCents: 0, targetDate: DateTime(2027), today: today), isNull);
    expect(weeklySavingNeeded(remainingCents: 100, targetDate: today, today: today), isNull);
  });

  test('compact ringgit labels', () {
    expect(compactRinggit(45000), '450');
    expect(compactRinggit(123000), '1.2k');
    expect(compactRinggit(1250000), '13k');
  });
}
