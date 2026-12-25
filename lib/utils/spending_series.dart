import '../models/transaction_record.dart';
import 'date_utils.dart';
import 'report_calculator.dart';

/// How the semester spending chart groups expenses.
enum SpendingPeriod { day, week }

/// Bars for the semester spending chart plus the numbers shown above it.
class SpendingSeries {
  final SpendingPeriod period;

  /// Expenses per bar (sen).
  final List<int> values;

  /// First day of each bar.
  final List<DateTime> starts;

  /// Bar that contains today (null before the semester starts).
  final int? currentIndex;

  /// Planned spending per bar: planned per day, or × 7 for a week.
  final int plannedCents;

  /// Bars up to and including today (later weeks are still to come).
  final int elapsedCount;

  /// Highest bar so far (null when nothing has been spent).
  final int? highestIndex;

  /// Average per bar so far.
  final int averageCents;

  /// Bars so far that went above [plannedCents].
  final int overPlanCount;

  const SpendingSeries({
    required this.period,
    required this.values,
    required this.starts,
    required this.currentIndex,
    required this.plannedCents,
    required this.elapsedCount,
    required this.highestIndex,
    required this.averageCents,
    required this.overPlanCount,
  });

  bool get isEmpty => values.isEmpty;
}

/// Builds the day or week bars for a semester from [start] to [end].
///  - Week: every week of the semester; weeks after today are 0.
///  - Day: every day from [start] up to today (or [end]).
/// [excludeCategoryKeys] leaves out fixed costs (tuition, hostel, bills).
SpendingSeries buildSpendingSeries({
  required Iterable<TransactionRecord> transactions,
  required DateTime start,
  required DateTime end,
  required DateTime today,
  required int plannedDailyCents,
  required SpendingPeriod period,
  Set<String> excludeCategoryKeys = const {},
}) {
  final s = AppDates.dateOnly(start);
  final e = AppDates.dateOnly(end);
  final t = AppDates.dateOnly(today);
  final started = !t.isBefore(s);

  List<int> values;
  List<DateTime> starts;
  int? current;
  if (period == SpendingPeriod.week) {
    final weeks = weeklyExpenses(transactions, s, e, excludeCategoryKeys: excludeCategoryKeys);
    values = [for (final w in weeks) w.cents];
    starts = [for (final w in weeks) w.weekStart];
    if (started && weeks.isNotEmpty) {
      current = t.isAfter(e) ? weeks.length - 1 : AppDates.daysBetween(s, t) ~/ 7;
    }
  } else {
    final until = t.isAfter(e) ? e : t;
    final days = started ? dailyExpensesBetween(transactions, s, until, excludeCategoryKeys: excludeCategoryKeys) : <DayAmount>[];
    values = [for (final d in days) d.cents];
    starts = [for (final d in days) d.day];
    if (days.isNotEmpty) current = days.length - 1;
  }

  final elapsed = current == null ? 0 : current + 1;
  final planned = period == SpendingPeriod.week ? plannedDailyCents * 7 : plannedDailyCents;
  int? highest;
  var total = 0;
  var over = 0;
  for (var i = 0; i < elapsed; i++) {
    total += values[i];
    if (values[i] > 0 && (highest == null || values[i] > values[highest])) highest = i;
    if (planned > 0 && values[i] > planned) over++;
  }

  return SpendingSeries(
    period: period,
    values: values,
    starts: starts,
    currentIndex: current,
    plannedCents: planned,
    elapsedCount: elapsed,
    highestIndex: highest,
    averageCents: elapsed == 0 ? 0 : total ~/ elapsed,
    overPlanCount: over,
  );
}
