import '../models/transaction_record.dart';
import 'budget_calculator.dart';
import 'date_utils.dart';
import 'money.dart';

// =====================================================================
// Spending Insights detail screen calculations (unit-tested).
// =====================================================================

/// Average spending per day from the 1st of the month to [today].
int averageDailySpending(Iterable<TransactionRecord> transactions, DateTime today) {
  final start = AppDates.firstOfMonth(today);
  var total = 0;
  for (final t in transactions) {
    if (t.isExpense && AppDates.isWithin(t.date, start, today)) total += t.amountCents;
  }
  final days = AppDates.daysBetween(start, today) + 1;
  return total == 0 ? 0 : Money.divide(total, days);
}

class BudgetPerformance {
  final int withinLimit;
  final int total;
  const BudgetPerformance(this.withinLimit, this.total);
  int get overLimit => total - withinLimit;
}

/// Budgets not yet exceeded (ok, near or exactly reached count as within).
BudgetPerformance budgetPerformance(List<BudgetStatus> statuses) {
  final within = statuses.where((s) => s.level != BudgetLevel.exceeded).length;
  return BudgetPerformance(within, statuses.length);
}

class MonthTotal {
  final DateTime month; // first day of month
  final int expenseCents;
  const MonthTotal(this.month, this.expenseCents);
}

/// Expense total for every month from [from] to [to] (months with no
/// spending are included as 0 so the trend is not misleading).
List<MonthTotal> monthlyTrend(Iterable<TransactionRecord> transactions, DateTime from, DateTime to) {
  if (to.isBefore(from)) return const [];
  final totals = <String, int>{};
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, from, to)) continue;
    final key = '${t.date.year}-${t.date.month}';
    totals[key] = (totals[key] ?? 0) + t.amountCents;
  }
  final result = <MonthTotal>[];
  var m = AppDates.firstOfMonth(from);
  final last = AppDates.firstOfMonth(to);
  while (!m.isAfter(last)) {
    result.add(MonthTotal(m, totals['${m.year}-${m.month}'] ?? 0));
    m = DateTime(m.year, m.month + 1, 1);
  }
  return result;
}
