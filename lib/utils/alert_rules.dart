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
    final name = s.budget.isOverall ? 'monthly budget' : '${s.budget.categoryName ?? 'category'} budget';
    switch (s.level) {
      case BudgetLevel.near:
        drafts.add(NotificationDraft(
          type: 'budget_80',
          title: '80% of your $name used',
          message: 'You have used ${s.percent.round()}% of your $name for $monthName. '
              '${Money.format(s.remainingCents)} left.',
          dedupeKey: 'budget_80:$monthKey:$id',
        ));
        break;
      case BudgetLevel.reached:
        drafts.add(NotificationDraft(
          type: 'budget_100',
          title: 'Your $name is fully used',
          message: 'You have spent the full ${Money.format(s.limitCents)} of your $name for $monthName.',
          dedupeKey: 'budget_100:$monthKey:$id',
        ));
        break;
      case BudgetLevel.exceeded:
        drafts.add(NotificationDraft(
          type: 'budget_exceeded',
          title: 'Over your $name',
          message: 'You are ${Money.format(-s.remainingCents)} over your $name for $monthName.',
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
    final label = survivalSourceLabel ?? 'budget';
    drafts.add(NotificationDraft(
      type: 'low_allowance',
      title: critical ? 'Your $label is used up' : 'Your $label is running low',
      message: critical
          ? 'There is no money left in your $label. Spend only on essentials.'
          : 'To last ${survival.daysRemaining} more days, spend at most '
              '${Money.format(survival.dailyLimitCents)} per day.',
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
      title: '${g.name}: target date is near',
      message: daysLeft == 0
          ? 'Today is the target date. ${Money.format(g.remainingCents)} still to save.'
          : '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left. ${Money.format(g.remainingCents)} still to save.',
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
      title: '${semesterPlan.name} ends soon',
      message: '${semesterSummary.daysRemaining} ${semesterSummary.daysRemaining == 1 ? 'day' : 'days'} left. '
          'Plan your budget for the next semester.',
      dedupeKey: 'semester_deadline:${semesterPlan.id}:${AppDates.toDb(semesterPlan.endDate)}',
    ));
  }

  return drafts;
}
