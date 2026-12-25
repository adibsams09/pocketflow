import '../l10n/app_strings.dart';
import '../models/app_notification.dart';
import '../models/savings_goal.dart';
import '../models/semester_plan.dart';
import 'budget_calculator.dart';
import 'date_utils.dart';
import 'finance_calculator.dart';
import 'money.dart';

/// Days before a deadline when a reminder is created.
const int deadlineReminderDays = 7;

/// Builds the alerts that should exist right now. Each alert has a unique
/// key, and the database ignores keys it already has, so calling this
/// many times never creates duplicates.
///
/// For a budget only the highest level reached is alerted (80% -> 100% ->
/// exceeded), to avoid several alerts for one transaction.
List<NotificationDraft> buildAlerts({
  required DateTime today,
  required List<BudgetStatus> budgets,
  SurvivalAssessment? survival,
  String? survivalSourceLabel,
  String? survivalPeriodId,
  required List<SavingsGoal> goals,
  SemesterPlan? semesterPlan,
  SemesterSummary? semesterSummary,
}) {
  final drafts = <NotificationDraft>[];
  final day = AppDates.dateOnly(today);
  final monthKey = AppDates.toDb(AppDates.firstOfMonth(day)).substring(0, 7); // e.g. 2026-11
  final monthName = AppDates.formatMonth(day);

  // ---- Budgets ----
  for (final s in budgets) {
    final id = s.budget.isOverall ? 'overall' : s.budget.categoryId!;
    final name = s.budget.isOverall ? S.current.nMonthlyBudget : S.current.nCategoryBudget(s.budget.categoryName ?? S.current.categoryWord);
    switch (s.level) {
      case BudgetLevel.near:
        drafts.add(NotificationDraft(
          type: 'budget_80',
          title: S.current.n80Title(name),
          message: S.current.n80Message(s.percent.round(), name, monthName, Money.format(s.remainingCents)),
          dedupeKey: 'budget_80:$monthKey:$id',
        ));
        break;
      case BudgetLevel.reached:
        drafts.add(NotificationDraft(
          type: 'budget_100',
          title: S.current.n100Title(name),
          message: S.current.n100Message(Money.format(s.limitCents), name, monthName),
          dedupeKey: 'budget_100:$monthKey:$id',
        ));
        break;
      case BudgetLevel.exceeded:
        drafts.add(NotificationDraft(
          type: 'budget_exceeded',
          title: S.current.nOverTitle(name),
          message: S.current.nOverMessage(Money.format(-s.remainingCents), name, monthName),
          dedupeKey: 'budget_exceeded:$monthKey:$id',
        ));
        break;
      case BudgetLevel.ok:
        break;
    }
  }

  // ---- Low allowance / semester funds (Survival Mode) ----
  if (survival != null &&
      survivalPeriodId != null &&
      (survival.level == SurvivalLevel.survival || survival.level == SurvivalLevel.critical)) {
    final critical = survival.level == SurvivalLevel.critical;
    final label = survivalSourceLabel ?? S.current.budgetLower;
    drafts.add(NotificationDraft(
      type: 'low_allowance',
      title: critical ? S.current.nUsedUp(label) : S.current.nRunningLow(label),
      message: critical
          ? S.current.nNoMoneyLeft(label)
          : S.current.nToLast(survival.daysRemaining, Money.format(survival.dailyLimitCents)),
      dedupeKey: 'low_allowance:$survivalPeriodId:${critical ? 'critical' : 'survival'}',
    ));
  }

  // ---- Savings goal deadlines ----
  for (final g in goals) {
    final target = g.targetDate;
    if (target == null || g.isCompleted || g.isReached) continue;
    final daysLeft = AppDates.daysBetween(day, target);
    if (daysLeft < 0 || daysLeft > deadlineReminderDays) continue;
    drafts.add(NotificationDraft(
      type: 'savings_deadline',
      title: S.current.nGoalNear(g.name),
      message: daysLeft == 0
          ? S.current.nGoalToday(Money.format(g.remainingCents))
          : S.current.nGoalDaysLeft(daysLeft, Money.format(g.remainingCents)),
      dedupeKey: 'savings_deadline:${g.id}:${AppDates.toDb(target)}',
    ));
  }

  // ---- Semester ending ----
  if (semesterPlan != null &&
      semesterPlan.id != null &&
      semesterSummary != null &&
      semesterSummary.status == SemesterStatus.ongoing &&
      semesterSummary.daysRemaining <= deadlineReminderDays) {
    drafts.add(NotificationDraft(
      type: 'semester_deadline',
      title: S.current.nSemesterEndsSoon(semesterPlan.name),
      message: S.current.nSemesterDaysLeft(semesterSummary.daysRemaining),
      dedupeKey: 'semester_deadline:${semesterPlan.id}:${AppDates.toDb(semesterPlan.endDate)}',
    ));
  }

  return drafts;
}
