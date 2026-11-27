import '../models/recurring_transaction.dart';
import '../models/transaction_record.dart';
import 'date_utils.dart';

/// A possible recurring expense found in the student's records.
class RecurringSuggestion {
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final String title;
  final int amountCents;
  final int dayOfMonth;

  const RecurringSuggestion({
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.title,
    required this.amountCents,
    required this.dayOfMonth,
  });

  /// Used to hide a suggestion the student dismissed.
  String get key => '$categoryId:$amountCents:$dayOfMonth';
}

/// Amounts within 10% of each other count as "the same".
const double similarAmountTolerance = 0.10;

/// Days of month within 3 days of each other count as "the same day".
const int similarDayTolerance = 3;

bool _similarAmount(int a, int b) {
  final bigger = a > b ? a : b;
  if (bigger == 0) return false;
  return (a - b).abs() <= bigger * similarAmountTolerance;
}

/// Rule-based detection (no AI): an expense in the same category, with a
/// similar amount and on a similar day of the month, in BOTH of the last
/// two full months, is suggested as a monthly recurring expense.
/// Records already created by a recurring item, and expenses already
/// covered by an active recurring item, are ignored.
List<RecurringSuggestion> detectMonthlyPatterns({
  required List<TransactionRecord> transactions,
  required List<RecurringTransaction> recurring,
  required DateTime today,
}) {
  final lastMonthStart = AppDates.firstOfPreviousMonth(today);
  final lastMonthEnd = AppDates.lastOfMonth(lastMonthStart);
  final twoMonthsAgoStart = AppDates.firstOfPreviousMonth(lastMonthStart);
  final twoMonthsAgoEnd = AppDates.lastOfMonth(twoMonthsAgoStart);

  bool candidate(TransactionRecord t) => t.isExpense && !t.isRecurring;

  final older = transactions
      .where((t) => candidate(t) && AppDates.isWithin(t.date, twoMonthsAgoStart, twoMonthsAgoEnd))
      .toList();
  final recent = transactions
      .where((t) => candidate(t) && AppDates.isWithin(t.date, lastMonthStart, lastMonthEnd))
      .toList();

  final suggestions = <RecurringSuggestion>[];
  final usedCategories = <String>{};

  for (final b in recent) {
    if (usedCategories.contains(b.categoryId)) continue;

    final alreadyCovered = recurring.any((r) =>
        r.isActive && r.isExpense && r.categoryId == b.categoryId && _similarAmount(r.amountCents, b.amountCents));
    if (alreadyCovered) continue;

    final match = older.any((a) =>
        a.categoryId == b.categoryId &&
        _similarAmount(a.amountCents, b.amountCents) &&
        (a.date.day - b.date.day).abs() <= similarDayTolerance);
    if (!match) continue;

    usedCategories.add(b.categoryId);
    suggestions.add(RecurringSuggestion(
      categoryId: b.categoryId,
      categoryName: b.categoryName,
      categoryIcon: b.categoryIcon,
      title: b.title,
      amountCents: b.amountCents,
      dayOfMonth: b.date.day,
    ));
  }
  return suggestions;
}
