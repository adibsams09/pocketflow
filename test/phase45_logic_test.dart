import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/transaction_category.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/utils/allowance_renewal.dart';
import 'package:mybudget_flutter/utils/budget_suggestion.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/quick_entry.dart';

int _n = 0;

TransactionRecord tx(int cents, DateTime date,
    {String type = 'expense', String categoryId = 'food', String title = 'Nasi lemak', String? recurringId}) {
  _n++;
  return TransactionRecord(
    id: 't$_n',
    type: type,
    categoryId: categoryId,
    amountCents: cents,
    title: title,
    note: null,
    date: date,
    categoryName: categoryId,
    categoryKey: null,
    categoryIcon: 'restaurant',
    isEssential: true,
    recurringId: recurringId,
    source: recurringId == null ? 'manual' : 'recurring',
  );
}

TransactionCategory cat(String id, String key, {String type = 'expense'}) => TransactionCategory(
      id: id,
      userId: null,
      type: type,
      key: key,
      name: key,
      icon: 'more_horiz',
      isEssential: true,
      sortOrder: 0,
    );

void main() {
  group('Dates', () {
    test('addMonths clamps to the end of shorter months', () {
      expect(AppDates.addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(AppDates.addMonths(DateTime(2026, 11, 15), 3), DateTime(2027, 2, 15));
      expect(AppDates.addOneMonth(DateTime(2028, 1, 31)), DateTime(2028, 2, 29)); // leap year
    });
  });

  group('Allowance auto-renew', () {
    final monthly = AllowancePeriod(
      id: 'a1',
      source: 'family_allowance',
      amountCents: 80000,
      receivedDate: DateTime(2026, 10, 1),
      nextAllowanceDate: DateTime(2026, 11, 1),
      commitmentsCents: 10000,
      reservedSavingsCents: 5000,
      autoRenew: true,
    );

    test('creates the next month on the next allowance date', () {
      final r = planRenewals(monthly, DateTime(2026, 11, 1));
      expect(r.length, 1);
      expect(r.first.receivedDate, DateTime(2026, 11, 1));
      expect(r.first.nextAllowanceDate, DateTime(2026, 12, 1));
      expect(r.first.amountCents, 80000);
      expect(r.first.commitmentsCents, 10000);
      expect(r.first.autoRenew, isTrue);
      expect(r.first.id, isNull);
    });

    test('nothing before the date, nothing when auto-renew is off', () {
      expect(planRenewals(monthly, DateTime(2026, 10, 31)), isEmpty);
      final off = AllowancePeriod(
        source: 'other',
        amountCents: 100,
        receivedDate: DateTime(2026, 10, 1),
        nextAllowanceDate: DateTime(2026, 11, 1),
      );
      expect(planRenewals(off, DateTime(2027, 1, 1)), isEmpty);
    });

    test('catches up missed months, at most 3 at a time', () {
      final r = planRenewals(monthly, DateTime(2027, 6, 1));
      expect(r.length, maxRenewalsPerRun);
      expect(r.map((p) => p.receivedDate), [DateTime(2026, 11, 1), DateTime(2026, 12, 1), DateTime(2027, 1, 1)]);
    });

    test('semester-length (day-based) periods keep the same length', () {
      final ptptn = AllowancePeriod(
        source: 'ptptn',
        amountCents: 250000,
        receivedDate: DateTime(2026, 9, 10),
        nextAllowanceDate: DateTime(2027, 2, 20), // not a whole number of months
        autoRenew: true,
      );
      final days = AppDates.daysBetween(ptptn.receivedDate, ptptn.nextAllowanceDate);
      final r = planRenewals(ptptn, DateTime(2027, 2, 20));
      expect(AppDates.daysBetween(r.first.receivedDate, r.first.nextAllowanceDate), days);
    });

    test('monthly spendable for budget suggestions', () {
      expect(monthlySpendableCents(monthly), 65000);
      final twoMonths = AllowancePeriod(
        source: 'other',
        amountCents: 120000,
        receivedDate: DateTime(2026, 11, 1),
        nextAllowanceDate: DateTime(2027, 1, 1),
      );
      expect(monthlySpendableCents(twoMonths), 60000);
    });
  });

  group('Quick entry', () {
    final today = DateTime(2026, 11, 30);
    final categories = [
      cat('food', 'campus_food'),
      cat('bus', 'transportation'),
      cat('print', 'assignment_printing'),
      cat('travel', 'travel_home'),
      cat('util', 'utilities'),
      cat('ptptn', 'ptptn', type: 'income'),
      cat('job', 'part_time_job', type: 'income'),
    ];

    test('frequent categories first, then default order', () {
      final ids = frequentCategoryIds(
        transactions: [
          tx(500, today, categoryId: 'bus'),
          tx(500, today, categoryId: 'bus'),
          tx(800, today, categoryId: 'print'),
        ],
        categories: categories,
        type: 'expense',
        limit: 4,
      );
      expect(ids, ['bus', 'print', 'food', 'travel']);
    });

    test('shortcuts need 3 matching manual expenses in 30 days', () {
      final s = findShortcuts([
        tx(600, today),
        tx(600, DateTime(2026, 11, 20)),
        tx(600, DateTime(2026, 11, 10), title: ' nasi LEMAK '),
        tx(600, DateTime(2026, 10, 1)), // too old
        tx(500, today, categoryId: 'bus', title: 'Bus'),
        tx(500, today, categoryId: 'bus', title: 'Bus'),
        tx(20000, today, title: 'Rent', recurringId: 'r1'),
        tx(20000, today, title: 'Rent', recurringId: 'r1'),
        tx(20000, today, title: 'Rent', recurringId: 'r1'),
      ], today);
      expect(s.length, 1);
      expect(s.first.amountCents, 600);
      expect(s.first.count, 3);
    });

    test('category suggestion learns from history first', () {
      final history = [tx(500, today, categoryId: 'print', title: 'Kedai Pak Ali')];
      expect(
        suggestCategory(description: 'kedai pak ali', type: 'expense', categories: categories, history: history)?.id,
        'print',
      );
    });

    test('keyword suggestions (English and Malay), whole words only', () {
      TransactionCategory? s(String d, {String type = 'expense'}) =>
          suggestCategory(description: d, type: type, categories: categories, history: const []);
      expect(s('Grab to campus')?.id, 'bus');
      expect(s('Cetak assignment')?.id, 'print');
      expect(s('AirAsia tiket')?.id, 'travel'); // not "air" -> utilities
      expect(s('Bil api TNB')?.id, 'util');
      expect(s('Nasi ayam')?.id, 'food');
      expect(s('Gaji part time', type: 'income')?.id, 'job');
      expect(s('PTPTN sem 2', type: 'income')?.id, 'ptptn');
      expect(s('xyz'), isNull);
      expect(s('a'), isNull);
    });
  });

  group('Budget suggestion', () {
    test('percentages add up to 100 and parts match their group', () {
      expect(suggestedGroups.fold<int>(0, (s, g) => s + g.percent), 100);
      for (final g in suggestedGroups) {
        if (g.parts.isEmpty) continue;
        expect(g.parts.fold<int>(0, (s, p) => s + p.percent), g.percent, reason: g.label);
      }
    });

    test('amounts from RM1,000 a month, rounded down to whole ringgit', () {
      final b = suggestCategoryBudgets(100000);
      expect(b['campus_food'], 30000);
      expect(b['transportation'], 12000);
      expect(b['travel_home'], 3000);
      expect(b['entertainment'], 10000);
      expect(b.values.fold<int>(0, (s, v) => s + v), 90000); // 10% buffer not assigned
      expect(percentOf(65050, 3), 1900); // RM19.51 -> RM19
      expect(suggestCategoryBudgets(0), isEmpty);
    });
  });
}
