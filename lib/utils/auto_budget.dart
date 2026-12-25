// =====================================================================
// Phase 5.1: automatic monthly budgets.
//
//  money per month  = allowance (after its commitments and reserved
//                     savings, per month)
//                   + extra income received this month (part-time job,
//                     internship, aid, ...; not PTPTN/scholarship, which the
//                     plan counts, and not the Allowance Tracker's own
//                     income records) — added 03/12/2026
//                   + semester plan (PTPTN/scholarship − tuition − hostel
//                     − other commitments − emergency savings, per month;
//                     the plan's own allowance is only counted when there
//                     is no allowance record, to avoid counting it twice)
//  goal savings     = for each active goal with a future target date:
//                     remaining ÷ months left (rounded up); capped at half
//                     of the money so a budget is always left
//  savings target   = (Phase 5.2) the student's own monthly target, or the
//                     suggestion: 10% of the money (whole RM10), never more
//                     than the reasonable maximum = money − essentials.
//                     Essentials = 80% of the money (food, transport,
//                     living, academic in the starting split) until there
//                     is a full month of records; then the student's actual
//                     average essential spending.
//  set aside        = the larger of the savings target and goal savings
//                     (the target includes goals), at most the money
//  spendable        = money − set aside (whole ringgit) = overall budget
//  Only the overall monthly budget is automatic (changed 03/12/2026 at the
//  developer's request: per-category limits cluttered the Budget tab and
//  did not fit categories a student does not use). Category limits are
//  optional and set by the student.
// These are rule-based starting points for the FYP, not research figures.
// =====================================================================

import '../constants/spending_groups.dart';
import '../models/allowance_period.dart';
import '../models/savings_goal.dart';
import '../models/semester_plan.dart';
import '../models/transaction_record.dart';
import 'allowance_renewal.dart';
import 'finance_calculator.dart';
import 'date_utils.dart';

/// Minimum expenses in a month for it to count when estimating essentials.
const int autoBudgetPatternMinExpenses = 5;

/// Phase 5.2: suggested monthly savings, as a percent of the money.
const int suggestedSavingsPercent = 10;

/// Essentials (food, transport, living, academic) in the starting split.
const int defaultEssentialPercent = 80;

/// Suggested and maximum reasonable monthly savings.
class SavingsAdvice {
  final int suggestedCents;
  final int maxReasonableCents;
  final int essentialsCents;
  final bool essentialsFromRecords;
  const SavingsAdvice({
    required this.suggestedCents,
    required this.maxReasonableCents,
    required this.essentialsCents,
    required this.essentialsFromRecords,
  });

  bool isReasonable(int targetCents) => targetCents <= maxReasonableCents;
}

int _floorToRm10(int cents) => cents <= 0 ? 0 : cents ~/ 1000 * 1000;

SavingsAdvice savingsAdvice(int moneyCents, {int? essentialsFromRecordsCents}) {
  final essentials = essentialsFromRecordsCents ?? moneyCents * defaultEssentialPercent ~/ 100;
  final maxReasonable = _floorToRm10(moneyCents - essentials);
  var suggested = _floorToRm10(moneyCents * suggestedSavingsPercent ~/ 100);
  if (suggested > maxReasonable) suggested = maxReasonable;
  return SavingsAdvice(
    suggestedCents: suggested,
    maxReasonableCents: maxReasonable,
    essentialsCents: essentials,
    essentialsFromRecords: essentialsFromRecordsCents != null,
  );
}

/// Average monthly spending on essential categories in the last full
/// months with enough expenses (5+, fees left out); null
/// when there is no full month yet.
int? essentialMonthlyCents(
  List<TransactionRecord> transactions,
  DateTime today, {
  int maxMonths = 2,
  Set<String> excludeKeys = semesterCommitmentCategoryKeys,
}) {
  var total = 0;
  var used = 0;
  var month = AppDates.firstOfPreviousMonth(today);
  for (var i = 0; i < maxMonths; i++) {
    final end = AppDates.lastOfMonth(month);
    final expenses = transactions
        .where((t) =>
            t.isExpense &&
            !excludeKeys.contains(t.categoryKey) &&
            AppDates.isWithin(t.date, month, end))
        .toList();
    if (expenses.length >= autoBudgetPatternMinExpenses) {
      used++;
      total += expenses.where((t) => t.isEssential).fold<int>(0, (s, t) => s + t.amountCents);
    }
    month = AppDates.firstOfPreviousMonth(month);
  }
  return used == 0 ? null : total ~/ used;
}

class GoalSaving {
  final String goalId;
  final String name;
  final int monthlyCents;
  const GoalSaving(this.goalId, this.name, this.monthlyCents);
}

class AutoBudgetResult {
  final int allowanceMonthlyCents;

  /// Can be negative when semester commitments are larger than PTPTN.
  final int semesterMonthlyCents;

  /// Extra income received this month (added to this month's money only).
  final int extraIncomeCents;
  final int moneyMonthlyCents;
  final List<GoalSaving> goalSavings;

  /// Amount actually set aside for goals (may be less than the total).
  final int goalSavingsCents;
  final bool goalsCapped;

  /// Phase 5.2: monthly savings target in use (own or suggested).
  final int savingsTargetCents;
  final bool isCustomTarget;
  final SavingsAdvice advice;

  /// Total set aside this month = max(target, goal savings), ≤ money.
  final int savingsCents;

  /// Overall monthly budget, whole ringgit. 0 = nothing to budget.
  final int spendableCents;

  const AutoBudgetResult({
    required this.allowanceMonthlyCents,
    required this.semesterMonthlyCents,
    this.extraIncomeCents = 0,
    required this.moneyMonthlyCents,
    required this.goalSavings,
    required this.goalSavingsCents,
    required this.goalsCapped,
    required this.savingsTargetCents,
    required this.isCustomTarget,
    required this.advice,
    required this.savingsCents,
    required this.spendableCents,
  });
  bool get targetReasonable => advice.isReasonable(savingsTargetCents);

  /// Goals need more than the savings target, so the goal amount is used.
  bool get goalsExceedTarget => goalSavingsCents > savingsTargetCents;
  int get goalSavingsNeededCents => goalSavings.fold(0, (s, g) => s + g.monthlyCents);
}

/// Semester money per month (see header). 0 when there is no usable plan.
/// Monthly bills (03/12/2026) are taken off as they are, per month.
int semesterMonthlyCents(SemesterPlan plan, {required bool hasAllowance}) {
  final funds = plan.ptptnScholarshipCents + (hasAllowance ? 0 : plan.allowanceCents);
  final commitments =
      plan.tuitionCents + plan.accommodationCents + plan.otherCommitmentsCents + plan.emergencySavingsCents;
  return (funds - commitments) * 30 ~/ plan.totalDays - plan.monthlyBillsCents;
}

/// Monthly saving needed for one goal; 0 when it has no future target date.
int monthlyGoalSavingCents(SavingsGoal goal, DateTime today) {
  final target = goal.targetDate;
  if (goal.isCompleted || target == null) return 0;
  final day = AppDates.dateOnly(today);
  if (!target.isAfter(day)) return 0;
  final remaining = goal.targetCents - goal.savedCents;
  if (remaining <= 0) return 0;
  final days = AppDates.daysBetween(day, target);
  final months = days <= 30 ? 1 : (days + 29) ~/ 30;
  return (remaining + months - 1) ~/ months;
}

/// Calculates this month's automatic budgets. Returns null when there is
/// no allowance and no current semester plan to base them on.
AutoBudgetResult? calculateAutoBudget({
  required AllowancePeriod? allowance,
  required SemesterPlan? plan,
  required List<SavingsGoal> goals,
  required List<TransactionRecord> transactions,
  required DateTime today,
  int? savingsTargetCents, // null = follow the suggestion
  Set<String> allowanceIncomeIds = const {},
}) {
  final day = AppDates.dateOnly(today);
  final usablePlan = plan != null && !day.isAfter(plan.endDate) ? plan : null;
  if (allowance == null && usablePlan == null) return null;

  final fromAllowance = allowance == null ? 0 : monthlySpendableCents(allowance);
  final fromSemester =
      usablePlan == null ? 0 : semesterMonthlyCents(usablePlan, hasAllowance: allowance != null);
  final extraIncome = extraIncomeBetween(
    transactions,
    AppDates.firstOfMonth(day),
    day,
    allowanceIncomeIds: allowanceIncomeIds,
    excludeKeys: excludedIncomeKeys(plan: usablePlan, hasAllowanceRecord: allowance != null),
  );
  final base = fromAllowance + fromSemester < 0 ? 0 : fromAllowance + fromSemester;
  final money = base + extraIncome;

  final goalSavings = <GoalSaving>[
    for (final g in goals)
      if (monthlyGoalSavingCents(g, day) > 0) GoalSaving(g.id, g.name, monthlyGoalSavingCents(g, day)),
  ];
  final needed = goalSavings.fold<int>(0, (s, g) => s + g.monthlyCents);
  final cap = money ~/ 2;
  final goalsPart = needed > cap ? cap : needed;

  final advice = savingsAdvice(
    money,
    essentialsFromRecordsCents: essentialMonthlyCents(
      transactions,
      day,
      excludeKeys: usablePlan?.commitmentCategoryKeys ?? semesterCommitmentCategoryKeys,
    ),
  );
  final target = savingsTargetCents ?? advice.suggestedCents;
  var setAside = target > goalsPart ? target : goalsPart;
  if (setAside > money) setAside = money;
  final spendable = (money - setAside) ~/ 100 * 100;

  return AutoBudgetResult(
    allowanceMonthlyCents: fromAllowance,
    semesterMonthlyCents: fromSemester,
    extraIncomeCents: extraIncome,
    moneyMonthlyCents: money,
    goalSavings: goalSavings,
    goalSavingsCents: goalsPart,
    goalsCapped: needed > cap,
    savingsTargetCents: target,
    isCustomTarget: savingsTargetCents != null,
    advice: advice,
    savingsCents: setAside,
    spendableCents: spendable,
  );
}

// ---------------------------------------------------------------------
// Phase 5.2: savings projection to the end of the semester.
//  saved in a past month = money per month + extra income that month
//                          − expenses recorded that month
//                          (tuition and hostel fees left out, because the
//                          money per month already excludes them). The
//                          spread monthly money is used instead of raw
//                          income so a lump-sum PTPTN month is not counted
//                          as "saved".
//  if you follow the plan = saved so far + target × months left (this
//                          month included)
// ---------------------------------------------------------------------

class MonthSaving {
  final DateTime month;
  final int savedCents;
  final bool onTrack;
  const MonthSaving(this.month, this.savedCents, this.onTrack);
}

class SavingsProjection {
  final DateTime semesterEnd;
  final int totalMonths;
  final int remainingMonths;
  final int targetCents;
  final List<MonthSaving> pastMonths;

  const SavingsProjection({
    required this.semesterEnd,
    required this.totalMonths,
    required this.remainingMonths,
    required this.targetCents,
    required this.pastMonths,
  });

  /// Target × every month of the semester.
  int get plannedTotalCents => targetCents * totalMonths;
  int get savedSoFarCents => pastMonths.fold(0, (s, m) => s + m.savedCents);

  /// Expected by the end of the semester if the plan is followed from now.
  int get projectedTotalCents => savedSoFarCents + targetCents * remainingMonths;
  bool get onTrack => savedSoFarCents >= targetCents * pastMonths.length;
}

int _monthIndex(DateTime d) => d.year * 12 + d.month;

SavingsProjection? projectSemesterSavings({
  required SemesterPlan? plan,
  required int moneyMonthlyCents,
  required int targetCents,
  required List<TransactionRecord> transactions,
  required DateTime today,
  Set<String> allowanceIncomeIds = const {},
  bool hasAllowanceRecord = false,
}) {
  final day = AppDates.dateOnly(today);
  if (plan == null || day.isAfter(plan.endDate)) return null;
  final excludeKeys = excludedIncomeKeys(plan: plan, hasAllowanceRecord: hasAllowanceRecord);
  final start = AppDates.firstOfMonth(plan.startDate);
  final end = AppDates.firstOfMonth(plan.endDate);
  final current = AppDates.firstOfMonth(day);
  final total = _monthIndex(end) - _monthIndex(start) + 1;
  if (total < 1) return null;

  final past = <MonthSaving>[];
  var month = start;
  while (_monthIndex(month) < _monthIndex(current)) {
    final last = AppDates.lastOfMonth(month);
    final spent = transactions
        .where((t) =>
            t.isExpense &&
            !plan.commitmentCategoryKeys.contains(t.categoryKey) &&
            AppDates.isWithin(t.date, month, last))
        .fold<int>(0, (s, t) => s + t.amountCents);
    final extra = extraIncomeBetween(transactions, month, last,
        allowanceIncomeIds: allowanceIncomeIds, excludeKeys: excludeKeys);
    final saved = moneyMonthlyCents + extra - spent;
    past.add(MonthSaving(month, saved, saved >= targetCents));
    month = DateTime(month.year, month.month + 1, 1);
  }
  final from = _monthIndex(current) > _monthIndex(start) ? current : start;
  final remaining = _monthIndex(end) - _monthIndex(from) + 1;

  return SavingsProjection(
    semesterEnd: plan.endDate,
    totalMonths: total,
    remainingMonths: remaining < 0 ? 0 : remaining,
    targetCents: targetCents,
    pastMonths: past,
  );
}
