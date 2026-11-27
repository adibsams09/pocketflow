import '../models/monthly_budget.dart';
import '../models/transaction_record.dart';
import 'date_utils.dart';

/// Budget level used for colours and alerts.
///  ok:       below 80%
///  near:     80% – 99%
///  reached:  exactly 100% (spent == limit)
///  exceeded: more than the limit
enum BudgetLevel { ok, near, reached, exceeded }

const double budgetWarningPercent = 80;

BudgetLevel budgetLevelFor(int spentCents, int limitCents) {
  if (limitCents <= 0) return spentCents > 0 ? BudgetLevel.exceeded : BudgetLevel.ok;
  if (spentCents > limitCents) return BudgetLevel.exceeded;
  if (spentCents == limitCents) return BudgetLevel.reached;
  if (spentCents * 100 >= limitCents * budgetWarningPercent) return BudgetLevel.near;
  return BudgetLevel.ok;
}

class BudgetStatus {
  final MonthlyBudget budget;
  final int spentCents;

  const BudgetStatus(this.budget, this.spentCents);

  int get limitCents => budget.limitCents;
  int get remainingCents => limitCents - spentCents;
  double get percent => limitCents <= 0 ? 0.0 : spentCents / limitCents * 100;
  BudgetLevel get level => budgetLevelFor(spentCents, limitCents);
}

/// Spending against each budget for one month. The overall budget counts
/// every expense in the month; category budgets count only their category.
/// The overall budget (if any) is returned first.
List<BudgetStatus> calculateBudgetStatuses({
  required List<MonthlyBudget> budgets,
  required List<TransactionRecord> transactions,
  required DateTime month,
}) {
  final start = AppDates.firstOfMonth(month);
  final end = AppDates.lastOfMonth(month);

  var total = 0;
  final byCategory = <String, int>{};
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, start, end)) continue;
    total += t.amountCents;
    byCategory[t.categoryId] = (byCategory[t.categoryId] ?? 0) + t.amountCents;
  }

  final result = <BudgetStatus>[];
  for (final b in budgets) {
    final spent = b.isOverall ? total : (byCategory[b.categoryId] ?? 0);
    result.add(BudgetStatus(b, spent));
  }
  result.sort((a, b) {
    if (a.budget.isOverall != b.budget.isOverall) return a.budget.isOverall ? -1 : 1;
    return b.percent.compareTo(a.percent);
  });
  return result;
}
