import '../models/transaction_record.dart';
import 'date_utils.dart';
import 'money.dart';

// =====================================================================
// Survival Mode detail: where spending is heading, and what to cut.
// Plain functions, unit-tested in test/phase4_logic_test.dart.
// =====================================================================

class SpendingProjection {
  /// Average spent per day so far in the period.
  final int averageDailyCents;

  /// averageDaily × days remaining
  final int projectedSpendCents;

  /// Money left now (can be negative).
  final int remainingCents;

  /// True when spending at the current pace will run out before the end.
  final bool willRunOut;

  /// Date the money runs out at the current pace (null if it does not).
  final DateTime? runOutDate;

  /// Days between running out and the end of the period.
  final int shortDays;

  /// Projected spending above what is left (0 if none).
  final int shortfallCents;

  const SpendingProjection({
    required this.averageDailyCents,
    required this.projectedSpendCents,
    required this.remainingCents,
    required this.willRunOut,
    required this.runOutDate,
    required this.shortDays,
    required this.shortfallCents,
  });
}

/// [daysElapsed] counts today (first day of the period = 1).
SpendingProjection projectSpending({
  required int spentCents,
  required int remainingCents,
  required int daysElapsed,
  required int daysRemaining,
  required DateTime today,
}) {
  final elapsed = daysElapsed < 1 ? 1 : daysElapsed;
  final average = spentCents > 0 ? Money.divide(spentCents, elapsed) : 0;
  final projected = average * daysRemaining;

  var willRunOut = false;
  DateTime? runOut;
  var shortDays = 0;
  if (remainingCents <= 0 && daysRemaining > 0) {
    willRunOut = true;
    runOut = AppDates.dateOnly(today);
    shortDays = daysRemaining;
  } else if (average > 0 && projected > remainingCents) {
    willRunOut = true;
    final daysLeft = remainingCents ~/ average; // whole days the money lasts
    runOut = AppDates.dateOnly(today).add(Duration(days: daysLeft));
    shortDays = daysRemaining - daysLeft;
    if (shortDays < 0) shortDays = 0;
  }

  final shortfall = projected - (remainingCents > 0 ? remainingCents : 0);

  return SpendingProjection(
    averageDailyCents: average,
    projectedSpendCents: projected,
    remainingCents: remainingCents,
    willRunOut: willRunOut,
    runOutDate: runOut,
    shortDays: shortDays,
    shortfallCents: willRunOut && shortfall > 0 ? shortfall : 0,
  );
}

/// Essential vs non-essential spending.
class EssentialSplit {
  final int essentialCents;
  final int nonEssentialCents;
  const EssentialSplit(this.essentialCents, this.nonEssentialCents);

  int get totalCents => essentialCents + nonEssentialCents;
  double get essentialPercent => totalCents == 0 ? 0.0 : essentialCents / totalCents * 100;
  double get nonEssentialPercent => totalCents == 0 ? 0.0 : nonEssentialCents / totalCents * 100;
}

EssentialSplit splitEssentials(Iterable<TransactionRecord> transactions, DateTime from, DateTime to) {
  var essential = 0;
  var other = 0;
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, from, to)) continue;
    if (t.isEssential) {
      essential += t.amountCents;
    } else {
      other += t.amountCents;
    }
  }
  return EssentialSplit(essential, other);
}

/// A suggested cut for one non-essential category.
class CutSuggestion {
  final String categoryName;
  final int spentCents;

  /// Suggested reduction over the rest of the period.
  final int cutCents;
  const CutSuggestion(this.categoryName, this.spentCents, this.cutCents);
}

/// Rule: cover the shortfall from non-essential categories, largest first,
/// never cutting more than what was spent in that category so far.
List<CutSuggestion> suggestCuts({
  required Iterable<TransactionRecord> transactions,
  required DateTime from,
  required DateTime to,
  required int shortfallCents,
}) {
  final byCategory = <String, int>{};
  for (final t in transactions) {
    if (!t.isExpense || t.isEssential || !AppDates.isWithin(t.date, from, to)) continue;
    byCategory[t.categoryName] = (byCategory[t.categoryName] ?? 0) + t.amountCents;
  }
  final sorted = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  final result = <CutSuggestion>[];
  var left = shortfallCents;
  for (final e in sorted) {
    if (left <= 0) break;
    final cut = e.value < left ? e.value : left;
    result.add(CutSuggestion(e.key, e.value, cut));
    left -= cut;
  }
  return result;
}
