import '../models/transaction_record.dart';
import 'date_utils.dart';
import 'money.dart';

// =====================================================================
// Phase 4.5 group 2: numbers for the Reports tab and detail screens.
// Plain functions, unit-tested in test/phase45_group2_test.dart.
// =====================================================================

class CategoryAmount {
  final String categoryId;
  final String name;
  final String icon;
  final int cents;

  /// Share of the total, 0 – 100.
  final double percent;
  const CategoryAmount(this.categoryId, this.name, this.icon, this.cents, this.percent);
}

/// Totals per category for [type] between [from] and [to], largest first.
List<CategoryAmount> categoryTotals(
  Iterable<TransactionRecord> transactions, {
  required String type,
  required DateTime from,
  required DateTime to,
}) {
  final cents = <String, int>{};
  final names = <String, String>{};
  final icons = <String, String>{};
  var total = 0;
  for (final t in transactions) {
    if (t.type != type || !AppDates.isWithin(t.date, from, to)) continue;
    cents[t.categoryId] = (cents[t.categoryId] ?? 0) + t.amountCents;
    names[t.categoryId] = t.categoryName;
    icons[t.categoryId] = t.categoryIcon;
    total += t.amountCents;
  }
  if (total == 0) return const [];
  final result = [
    for (final e in cents.entries) CategoryAmount(e.key, names[e.key]!, icons[e.key]!, e.value, e.value / total * 100),
  ]..sort((a, b) => b.cents.compareTo(a.cents));
  return result;
}

class DayAmount {
  final DateTime day;
  final int cents;
  const DayAmount(this.day, this.cents);
}

/// Expense total for every day of [month] up to [until] (inclusive).
/// Days without spending are 0 so the chart has no gaps.
List<DayAmount> dailyExpenses(Iterable<TransactionRecord> transactions, DateTime month, DateTime until) {
  final start = AppDates.firstOfMonth(month);
  final monthEnd = AppDates.lastOfMonth(month);
  final end = until.isBefore(monthEnd) ? AppDates.dateOnly(until) : monthEnd;
  if (end.isBefore(start)) return const [];
  final byDay = <int, int>{};
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, start, end)) continue;
    byDay[t.date.day] = (byDay[t.date.day] ?? 0) + t.amountCents;
  }
  return [for (var d = 1; d <= end.day; d++) DayAmount(DateTime(start.year, start.month, d), byDay[d] ?? 0)];
}

/// Totals for days 1–7, 8–14, 15–21, 22–28 and 29–end of a month, from the
/// month's [days] so far (starting on day 1). Together they always equal
/// the month's total. Weeks that have not started are left out.
List<WeekAmount> weeksOfMonth(List<DayAmount> days) => [
      for (var i = 0; i < days.length; i += 7)
        WeekAmount(days[i].day, days.skip(i).take(7).fold<int>(0, (sum, d) => sum + d.cents)),
    ];

class MonthFlow {
  final DateTime month; // first day
  final int incomeCents;
  final int expenseCents;
  const MonthFlow(this.month, this.incomeCents, this.expenseCents);
  int get netCents => incomeCents - expenseCents;
}

/// Income and expenses for the [count] months ending with [lastMonth].
List<MonthFlow> monthlyFlows(Iterable<TransactionRecord> transactions, DateTime lastMonth, {int count = 6}) {
  final last = AppDates.firstOfMonth(lastMonth);
  final months = [for (var i = count - 1; i >= 0; i--) DateTime(last.year, last.month - i, 1)];
  final income = <String, int>{};
  final expense = <String, int>{};
  for (final t in transactions) {
    final key = '${t.date.year}-${t.date.month}';
    if (t.isIncome) {
      income[key] = (income[key] ?? 0) + t.amountCents;
    } else {
      expense[key] = (expense[key] ?? 0) + t.amountCents;
    }
  }
  return [
    for (final m in months) MonthFlow(m, income['${m.year}-${m.month}'] ?? 0, expense['${m.year}-${m.month}'] ?? 0),
  ];
}

class WeekAmount {
  final DateTime weekStart;
  final int cents;
  const WeekAmount(this.weekStart, this.cents);
}

/// Expenses per 7-day block starting from [start] up to [until]
/// (semester week 1, week 2, ...). [excludeCategoryKeys] are left out
/// (e.g. tuition and hostel fees that are fixed costs).
List<WeekAmount> weeklyExpenses(
  Iterable<TransactionRecord> transactions,
  DateTime start,
  DateTime until, {
  Set<String> excludeCategoryKeys = const {},
}) {
  final s = AppDates.dateOnly(start);
  final u = AppDates.dateOnly(until);
  if (u.isBefore(s)) return const [];
  final weeks = AppDates.daysBetween(s, u) ~/ 7 + 1;
  final totals = List<int>.filled(weeks, 0);
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, s, u)) continue;
    if (excludeCategoryKeys.contains(t.categoryKey)) continue;
    totals[AppDates.daysBetween(s, t.date) ~/ 7] += t.amountCents;
  }
  return [for (var i = 0; i < weeks; i++) WeekAmount(s.add(Duration(days: i * 7)), totals[i])];
}

/// Expenses per day from [from] to [until] (both included). Categories in
/// [excludeCategoryKeys] (fixed costs such as tuition) are left out.
List<DayAmount> dailyExpensesBetween(
  Iterable<TransactionRecord> transactions,
  DateTime from,
  DateTime until, {
  Set<String> excludeCategoryKeys = const {},
}) {
  final f = AppDates.dateOnly(from);
  final u = AppDates.dateOnly(until);
  if (u.isBefore(f)) return const [];
  final days = AppDates.daysBetween(f, u) + 1;
  final totals = List<int>.filled(days, 0);
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, f, u)) continue;
    if (excludeCategoryKeys.contains(t.categoryKey)) continue;
    totals[AppDates.daysBetween(f, t.date)] += t.amountCents;
  }
  return [for (var i = 0; i < days; i++) DayAmount(f.add(Duration(days: i)), totals[i])];
}

/// How much to save per week to reach [remainingCents] by [targetDate]
/// (rounded up to the sen). Null when there is no date, nothing left, or
/// the date has passed.
int? weeklySavingNeeded({required int remainingCents, required DateTime? targetDate, required DateTime today}) {
  if (targetDate == null || remainingCents <= 0) return null;
  final days = AppDates.daysBetween(AppDates.dateOnly(today), targetDate);
  if (days <= 0) return null;
  final weeks = (days + 6) ~/ 7; // round up
  return (remainingCents + weeks - 1) ~/ weeks;
}

/// Short label for a chart axis, e.g. 1250000 sen -> "12.5k", 45000 -> "450".
String compactRinggit(int cents) {
  final rm = cents / 100;
  if (rm >= 1000) {
    final k = rm / 1000;
    return '${k >= 10 ? k.round() : k.toStringAsFixed(1)}k';
  }
  return Money.format(cents, withDecimals: false).replaceFirst('RM ', '');
}
