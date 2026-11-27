import '../models/recurring_transaction.dart';
import 'date_utils.dart';

/// The occurrence after [current]. Monthly items keep the day of month of
/// [start] (31st -> last day of shorter months, then back to 31st).
DateTime nextOccurrence({
  required DateTime current,
  required DateTime start,
  required RecurringFrequency frequency,
}) {
  if (frequency == RecurringFrequency.weekly) {
    return DateTime(current.year, current.month, current.day + 7);
  }
  final anchorDay = start.day;
  final lastDay = DateTime(current.year, current.month + 2, 0).day;
  return DateTime(current.year, current.month + 1, anchorDay > lastDay ? lastDay : anchorDay);
}

/// Result of checking one recurring item.
class DueResult {
  /// Dates that should be recorded now (oldest first).
  final List<DateTime> dates;

  /// The new next due date after recording [dates].
  final DateTime nextDueDate;

  const DueResult(this.dates, this.nextDueDate);
}

/// Maximum number of missed occurrences recorded in one go.
const int maxOccurrencesPerRun = 12;

/// Works out which occurrences are due up to and including [today].
/// Inactive items never produce occurrences.
DueResult dueOccurrences(RecurringTransaction item, DateTime today, {int max = maxOccurrencesPerRun}) {
  final day = AppDates.dateOnly(today);
  final dates = <DateTime>[];
  var next = AppDates.dateOnly(item.nextDueDate);
  if (!item.isActive) return DueResult(dates, next);

  while (!next.isAfter(day) && dates.length < max) {
    dates.add(next);
    next = nextOccurrence(current: next, start: item.startDate, frequency: item.frequency);
  }
  return DueResult(dates, next);
}
