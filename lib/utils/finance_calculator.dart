import '../constants/spending_groups.dart';
import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../models/semester_plan.dart';
import '../models/transaction_record.dart';
import 'date_utils.dart';
import 'money.dart';

// =====================================================================
// All dashboard formulas live here as plain functions with no Flutter or
// Supabase code, so they can be unit-tested (test/finance_calculator_test).
// All money values are in sen (int).
// =====================================================================

/// Result of the Student Allowance Tracker calculation.
class AllowanceSummary {
  final int allowanceCents;
  final int commitmentsCents;
  final int reservedSavingsCents;

  /// allowance − commitments − reserved savings
  final int spendableCents;

  /// Other income received during the period (part-time job, extra money
  /// from family, ...). The income record linked to this allowance is not
  /// counted, so the allowance is never counted twice.
  final int extraIncomeCents;

  /// spendable + extra income
  final int availableCents;

  /// Expenses from the received date up to today.
  final int spentCents;

  /// available − spent (negative when overspent)
  final int remainingCents;

  /// spent ÷ available × 100 (can be above 100 when overspent)
  final double usagePercent;

  /// Days in the whole period (received date -> next allowance date).
  final int totalDays;

  /// Days left until the next allowance (0 when the date has passed).
  final int daysRemaining;

  /// True when today is on or after the next allowance date.
  final bool isOverdue;

  /// Recommended daily spending now: remaining ÷ days remaining.
  final int dailyLimitCents;

  /// Daily spending planned at the start: spendable ÷ total days.
  final int plannedDailyCents;

  const AllowanceSummary({
    required this.allowanceCents,
    required this.commitmentsCents,
    required this.reservedSavingsCents,
    required this.spendableCents,
    required this.extraIncomeCents,
    required this.availableCents,
    required this.spentCents,
    required this.remainingCents,
    required this.usagePercent,
    required this.totalDays,
    required this.daysRemaining,
    required this.isOverdue,
    required this.dailyLimitCents,
    required this.plannedDailyCents,
  });
}

AllowanceSummary calculateAllowance({
  required AllowancePeriod period,
  required List<TransactionRecord> transactions,
  required DateTime today,
}) {
  final day = AppDates.dateOnly(today);
  final spendable =
      period.amountCents - period.commitmentsCents - period.reservedSavingsCents;

  var spent = 0;
  var extraIncome = 0;
  for (final t in transactions) {
    if (!AppDates.isWithin(t.date, period.receivedDate, day)) continue;
    if (t.isExpense) {
      spent += t.amountCents;
    } else if (t.id != period.incomeTransactionId) {
      extraIncome += t.amountCents;
    }
  }

  final available = spendable + extraIncome;
  final remaining = available - spent;

  var totalDays = AppDates.daysBetween(period.receivedDate, period.nextAllowanceDate);
  if (totalDays < 1) totalDays = 1;

  final untilNext = AppDates.daysBetween(day, period.nextAllowanceDate);
  final isOverdue = untilNext <= 0;
  final daysRemaining = isOverdue ? 0 : untilNext;

  // The planned daily amount stays based on the allowance itself, so extra
  // income makes the student's position look healthier, not the baseline.
  // When the next allowance date has passed, whatever is left is treated
  // as money for one day (the student should record the new allowance).
  final divisor = daysRemaining > 0 ? daysRemaining : 1;
  final dailyLimit = remaining > 0 ? Money.divide(remaining, divisor) : 0;
  final plannedDaily = spendable > 0 ? Money.divide(spendable, totalDays) : 0;

  return AllowanceSummary(
    allowanceCents: period.amountCents,
    commitmentsCents: period.commitmentsCents,
    reservedSavingsCents: period.reservedSavingsCents,
    spendableCents: spendable,
    extraIncomeCents: extraIncome,
    availableCents: available,
    spentCents: spent,
    remainingCents: remaining,
    usagePercent: _percent(spent, available),
    totalDays: totalDays,
    daysRemaining: daysRemaining,
    isOverdue: isOverdue,
    dailyLimitCents: dailyLimit,
    plannedDailyCents: plannedDaily,
  );
}

enum SemesterStatus { notStarted, ongoing, ended }

/// Result of the Semester Financial Overview calculation.
class SemesterSummary {
  /// allowance for the semester + PTPTN / scholarship + extra income so far
  final int totalFundsCents;

  /// Allowance counted for the semester: the allowance record spread over
  /// the semester when there is one, otherwise the plan's own allowance.
  final int allowanceFundsCents;
  final bool allowanceFromRecord;

  /// Income received in the semester so far that the plan does not already
  /// count (part-time job, internship, aid, ...).
  final int extraIncomeCents;

  /// tuition + accommodation + other commitments
  final int commitmentsCents;
  final int emergencySavingsCents;

  /// total funds − commitments − emergency savings
  final int spendableCents;

  /// Expenses in the semester so far, excluding tuition and hostel fees
  /// (already counted as commitments).
  final int spentCents;

  /// spendable − spent
  final int remainingCents;

  /// Days from start date to end date, both included.
  final int totalDays;

  /// Days left including today (0 after the semester ends).
  final int daysRemaining;

  /// Share of the semester that has passed, 0.0 – 1.0.
  final double elapsedFraction;

  final SemesterStatus status;

  /// remaining ÷ days remaining
  final int dailyLimitCents;

  /// spendable ÷ total days
  final int plannedDailyCents;

  const SemesterSummary({
    required this.totalFundsCents,
    this.allowanceFundsCents = 0,
    this.allowanceFromRecord = false,
    this.extraIncomeCents = 0,
    required this.commitmentsCents,
    required this.emergencySavingsCents,
    required this.spendableCents,
    required this.spentCents,
    required this.remainingCents,
    required this.totalDays,
    required this.daysRemaining,
    required this.elapsedFraction,
    required this.status,
    required this.dailyLimitCents,
    required this.plannedDailyCents,
  });

  int get weeklyLimitCents => dailyLimitCents * 7;

  /// A 30-day month at the daily limit (Home hero, style A).
  int get monthlyLimitCents => dailyLimitCents * 30;
}

/// Spendable funds for a plan (also used for the live preview in the form).
// ---------------------------------------------------------------------
// Extra income (fix 03/12/2026: the semester and the automatic budget now
// follow allowance edits and extra income).
// ---------------------------------------------------------------------

/// Income categories that a semester plan already counts as PTPTN /
/// scholarship, so records in them are not counted again.
const Set<String> plannedIncomeKeys = {'ptptn', 'scholarship'};

/// Income categories not to count as extra income. PTPTN / Scholarship
/// records are left out only for older plans that still hold their own
/// money ("Money for this semester"); new plans take PTPTN from the
/// allowance record, whose income records are excluded by id. Family
/// Allowance is left out when such a plan has its own semester allowance
/// and there is no allowance record.
Set<String> excludedIncomeKeys({required SemesterPlan? plan, required bool hasAllowanceRecord}) => {
      if (plan != null && plan.hasPlanFunds) ...plannedIncomeKeys,
      if (!hasAllowanceRecord && plan != null && plan.allowanceCents > 0) 'family_allowance',
    };

/// Income between [from] and [to] (inclusive) that is not already planned:
/// not the income created by the Allowance Tracker ([allowanceIncomeIds])
/// and not in [excludeKeys].
int extraIncomeBetween(
  List<TransactionRecord> transactions,
  DateTime from,
  DateTime to, {
  Set<String> allowanceIncomeIds = const {},
  Set<String> excludeKeys = plannedIncomeKeys,
}) {
  var total = 0;
  for (final t in transactions) {
    if (t.isExpense) continue;
    if (allowanceIncomeIds.contains(t.id) || excludeKeys.contains(t.categoryKey)) continue;
    if (AppDates.isWithin(t.date, from, to)) total += t.amountCents;
  }
  return total;
}

int semesterSpendableCents(SemesterPlan plan) {
  return plan.allowanceCents +
      plan.ptptnScholarshipCents -
      plan.tuitionCents -
      plan.accommodationCents -
      plan.otherCommitmentsCents -
      plan.billsForSemesterCents -
      plan.emergencySavingsCents;
}

/// [allowanceMonthlyCents] / [hasAllowanceRecord]: the current allowance
/// record (money per month after its commitments). When there is one it is
/// spread over the semester instead of the plan's own allowance, so editing
/// the allowance updates the semester. Extra income received during the
/// semester is added as well.
SemesterSummary calculateSemester({
  required SemesterPlan plan,
  required List<TransactionRecord> transactions,
  required DateTime today,
  int allowanceMonthlyCents = 0,
  bool hasAllowanceRecord = false,
  Set<String> allowanceIncomeIds = const {},
}) {
  final day = AppDates.dateOnly(today);
  final totalDays = plan.totalDays;
  final countUntil = day.isAfter(plan.endDate) ? plan.endDate : day;

  final allowanceFunds = hasAllowanceRecord ? allowanceMonthlyCents * totalDays ~/ 30 : plan.allowanceCents;
  final extraIncome = extraIncomeBetween(
    transactions,
    plan.startDate,
    countUntil,
    allowanceIncomeIds: allowanceIncomeIds,
    excludeKeys: excludedIncomeKeys(plan: plan, hasAllowanceRecord: hasAllowanceRecord),
  );
  final funds = allowanceFunds + plan.ptptnScholarshipCents + extraIncome;
  final commitments =
      plan.tuitionCents + plan.accommodationCents + plan.otherCommitmentsCents + plan.billsForSemesterCents;
  final spendable = funds - commitments - plan.emergencySavingsCents;
  final excludedSpending = plan.commitmentCategoryKeys;

  SemesterStatus status;
  int daysRemaining;
  if (day.isBefore(plan.startDate)) {
    status = SemesterStatus.notStarted;
    daysRemaining = totalDays;
  } else if (day.isAfter(plan.endDate)) {
    status = SemesterStatus.ended;
    daysRemaining = 0;
  } else {
    status = SemesterStatus.ongoing;
    daysRemaining = AppDates.daysBetween(day, plan.endDate) + 1;
  }

  var spent = 0;
  for (final t in transactions) {
    if (!t.isExpense) continue;
    if (excludedSpending.contains(t.categoryKey)) continue;
    if (AppDates.isWithin(t.date, plan.startDate, countUntil)) {
      spent += t.amountCents;
    }
  }

  final remaining = spendable - spent;
  final dailyLimit =
      (remaining > 0 && daysRemaining > 0) ? Money.divide(remaining, daysRemaining) : 0;
  final plannedDaily = spendable > 0 ? Money.divide(spendable, totalDays) : 0;
  final elapsed = (totalDays - daysRemaining) / totalDays;

  return SemesterSummary(
    totalFundsCents: funds,
    allowanceFundsCents: allowanceFunds,
    allowanceFromRecord: hasAllowanceRecord,
    extraIncomeCents: extraIncome,
    commitmentsCents: commitments,
    emergencySavingsCents: plan.emergencySavingsCents,
    spendableCents: spendable,
    spentCents: spent,
    remainingCents: remaining,
    totalDays: totalDays,
    daysRemaining: daysRemaining,
    elapsedFraction: elapsed.clamp(0.0, 1.0).toDouble(),
    status: status,
    dailyLimitCents: dailyLimit,
    plannedDailyCents: plannedDaily,
  );
}

// ---------------------------------------------------------------------
// Student Survival Mode
// ---------------------------------------------------------------------

enum SurvivalLevel { healthy, caution, survival, critical }

class SurvivalAssessment {
  final SurvivalLevel level;
  final int remainingCents;
  final int dailyLimitCents;
  final int plannedDailyCents;
  final int daysRemaining;

  /// current daily limit ÷ planned daily limit (1.0 = on track)
  final double ratio;

  const SurvivalAssessment({
    required this.level,
    required this.remainingCents,
    required this.dailyLimitCents,
    required this.plannedDailyCents,
    required this.daysRemaining,
    required this.ratio,
  });

  bool get showBanner => level != SurvivalLevel.healthy;
}

/// Thresholds approved for the FYP.
const double cautionRatio = 0.85;
const double survivalRatio = 0.50;

/// Rule-based assessment:
/// - critical: no money left (remaining ≤ 0)
/// - survival: current daily limit < 50% of the planned daily limit
/// - caution:  current daily limit < 85% of the planned daily limit
/// - healthy:  otherwise (or when the period has no days left)
SurvivalAssessment assessSurvival({
  required int remainingCents,
  required int dailyLimitCents,
  required int plannedDailyCents,
  required int daysRemaining,
}) {
  double ratio;
  SurvivalLevel level;

  if (remainingCents <= 0) {
    level = SurvivalLevel.critical;
    ratio = 0;
  } else if (plannedDailyCents <= 0 || daysRemaining <= 0) {
    level = SurvivalLevel.healthy;
    ratio = 1;
  } else {
    ratio = dailyLimitCents / plannedDailyCents;
    if (ratio < survivalRatio) {
      level = SurvivalLevel.survival;
    } else if (ratio < cautionRatio) {
      level = SurvivalLevel.caution;
    } else {
      level = SurvivalLevel.healthy;
    }
  }

  return SurvivalAssessment(
    level: level,
    remainingCents: remainingCents,
    dailyLimitCents: dailyLimitCents,
    plannedDailyCents: plannedDailyCents,
    daysRemaining: daysRemaining,
    ratio: ratio,
  );
}

/// Whether the semester should be used for Survival Mode instead of the
/// allowance: when it is at a worse level, or at the same warning level with
/// a lower daily limit. The allowance can look fine while the semester, which
/// also sets aside fees, bills and savings, is almost used up.
bool semesterNeedsMoreCare(SurvivalAssessment allowance, SurvivalAssessment semester) {
  if (semester.level != allowance.level) return semester.level.index > allowance.level.index;
  return semester.showBanner && semester.dailyLimitCents < allowance.dailyLimitCents;
}

/// The non-essential category with the most spending in [from]..[to],
/// used to suggest where to cut back. Null if there is none.
CategoryTotal? topNonEssentialCategory({
  required List<TransactionRecord> transactions,
  required DateTime from,
  required DateTime to,
}) {
  final totals = <String, int>{};
  for (final t in transactions) {
    if (!t.isExpense || t.isEssential) continue;
    if (!AppDates.isWithin(t.date, from, to)) continue;
    totals[t.categoryName] = (totals[t.categoryName] ?? 0) + t.amountCents;
  }
  if (totals.isEmpty) return null;
  final top = totals.entries.reduce((a, b) => a.value >= b.value ? a : b);
  return CategoryTotal(top.key, top.value);
}

class CategoryTotal {
  final String name;
  final int cents;
  const CategoryTotal(this.name, this.cents);
}

// ---------------------------------------------------------------------
// Student Spending Insights
// ---------------------------------------------------------------------

/// Minimum number of expenses before an insight sentence is shown.
const int minExpensesForInsight = 3;

class GroupTotal {
  final SpendingGroup group;
  final int cents;

  /// Share of total spending, 0 – 100.
  final double percent;
  const GroupTotal(this.group, this.cents, this.percent);
}

/// Expense totals per student spending group, largest first.
List<GroupTotal> groupSpending(Iterable<TransactionRecord> expenses) {
  final totals = <String, int>{};
  var total = 0;
  for (final t in expenses) {
    if (!t.isExpense) continue;
    final g = spendingGroupFor(t.categoryKey);
    totals[g.key] = (totals[g.key] ?? 0) + t.amountCents;
    total += t.amountCents;
  }
  if (total == 0) return const [];

  final result = <GroupTotal>[];
  for (final g in spendingGroups) {
    final cents = totals[g.key] ?? 0;
    if (cents > 0) result.add(GroupTotal(g, cents, cents / total * 100));
  }
  result.sort((a, b) => b.cents.compareTo(a.cents));
  return result;
}

/// One-sentence insight about this month's spending, or null when there
/// is not enough data. Compares the top group with last month only when
/// last month also has enough data (avoids misleading comparisons).
String? buildSpendingInsight({
  required List<TransactionRecord> thisMonth,
  required List<TransactionRecord> lastMonth,
}) {
  final expenses = thisMonth.where((t) => t.isExpense).toList();
  if (expenses.length < minExpensesForInsight) return null;

  final groups = groupSpending(expenses);
  if (groups.isEmpty) return null;
  final top = groups.first;

  var sentence =
      S.current.insBiggest(top.group.label, top.percent.round());

  final lastExpenses = lastMonth.where((t) => t.isExpense).toList();
  if (lastExpenses.length >= minExpensesForInsight) {
    var lastCents = 0;
    for (final t in lastExpenses) {
      if (spendingGroupFor(t.categoryKey).key == top.group.key) lastCents += t.amountCents;
    }
    if (lastCents > 0) {
      final change = ((top.cents - lastCents) / lastCents * 100).round();
      if (change > 0) {
        sentence += ' ${S.current.insMore(change)}';
      } else if (change < 0) {
        sentence += ' ${S.current.insLess(change.abs())}';
      }
    }
  }
  return sentence;
}

/// Totals of income and expenses within a date range.
class PeriodTotals {
  final int incomeCents;
  final int expenseCents;
  final int expenseCount;
  const PeriodTotals(this.incomeCents, this.expenseCents, this.expenseCount);
  int get netCents => incomeCents - expenseCents;
}

PeriodTotals totalsBetween(List<TransactionRecord> transactions, DateTime from, DateTime to) {
  var income = 0;
  var expense = 0;
  var count = 0;
  for (final t in transactions) {
    if (!AppDates.isWithin(t.date, from, to)) continue;
    if (t.isIncome) {
      income += t.amountCents;
    } else {
      expense += t.amountCents;
      count++;
    }
  }
  return PeriodTotals(income, expense, count);
}

double _percent(int part, int whole) {
  if (whole <= 0) return part > 0 ? 100.0 : 0.0;
  return part / whole * 100;
}
