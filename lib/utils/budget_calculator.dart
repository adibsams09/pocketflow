import '../models/monthly_budget.dart';
import '../models/semester_plan.dart';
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

/// Expense categories the overall monthly budget should NOT count for
/// [month] (fix 24/12/2026). Tuition, college/hostel fees and the plan's
/// monthly bills are paid from the semester plan, which the automatic budget
/// already spreads over the months. Counting the actual payment again would
/// show a false "over budget". Empty when no plan covers that month.
Set<String> overallBudgetExcludedKeys(SemesterPlan? plan, DateTime month) {
  if (plan == null) return const {};
  final start = AppDates.firstOfMonth(month);
  final end = AppDates.lastOfMonth(month);
  final overlaps = !plan.startDate.isAfter(end) && !plan.endDate.isBefore(start);
  return overlaps ? plan.commitmentCategoryKeys : const {};
}

/// Spending against each budget for one month. The overall budget counts
/// every expense in the month except categories in [excludeFromOverall]
/// (see [overallBudgetExcludedKeys]); category budgets count only their
/// category. The overall budget (if any) is returned first.
List<BudgetStatus> calculateBudgetStatuses({
  required List<MonthlyBudget> budgets,
  required List<TransactionRecord> transactions,
  required DateTime month,
  Set<String> excludeFromOverall = const {},
}) {
  final start = AppDates.firstOfMonth(month);
  final end = AppDates.lastOfMonth(month);

  var total = 0;
  final byCategory = <String, int>{};
  for (final t in transactions) {
    if (!t.isExpense || !AppDates.isWithin(t.date, start, end)) continue;
    if (!excludeFromOverall.contains(t.categoryKey)) total += t.amountCents;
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

/// The overall monthly budget used (%), or null when there is none.
double? overallBudgetPercent(Iterable<BudgetStatus> statuses) {
  for (final s in statuses) {
    if (s.budget.isOverall) return s.percent;
  }
  return null;
}
