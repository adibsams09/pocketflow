import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/semester_plan.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// 2. Semester Financial Overview.
class SemesterOverviewCard extends StatelessWidget {
  final SemesterPlan? plan;
  final SemesterSummary? summary;
  final VoidCallback onCreate;
  final VoidCallback onEdit;

  /// Opens the full semester screen (null = card is not tappable).
  final VoidCallback? onOpen;

  /// Phase 5.2: savings expected by the end of the semester (null = hide).
  final int? projectedSavingsCents;

  const SemesterOverviewCard({
    super.key,
    this.onOpen,
    this.projectedSavingsCents,
    required this.plan,
    required this.summary,
    required this.onCreate,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final s = summary;

    if (p == null || s == null) {
      return DashboardCard(
        title: context.s.semesterOverview,
        icon: Icons.calendar_month_outlined,
        child: EmptyStateContent(
          icon: Icons.event_note_outlined,
          title: context.s.planYourSemester,
          message: context.s.planYourSemesterHint,
          buttonLabel: context.s.createSemesterPlan,
          onPressed: onCreate,
        ),
      );
    }

    if (s.status == SemesterStatus.ended) {
      return DashboardCard(
        title: context.s.semesterOverview,
        icon: Icons.calendar_month_outlined,
        actionLabel: context.s.edit,
        onAction: onEdit,
        child: EmptyStateContent(
          icon: Icons.celebration_outlined,
          title: context.s.semesterHasEnded(p.name),
          message: context.s.semesterEndedOn(AppDates.format(p.endDate)),
          buttonLabel: context.s.planNextSemester,
          onPressed: onCreate,
        ),
      );
    }

    final notStarted = s.status == SemesterStatus.notStarted;
    final startsIn = AppDates.daysBetween(AppDates.today(), p.startDate);
    final overspent = s.remainingCents < 0;

    return DashboardCard(
      title: context.s.semesterOverview,
      icon: Icons.calendar_month_outlined,
      actionLabel: context.s.edit,
      onAction: onEdit,
      onTap: onOpen,
      tapHint: context.s.weeklySpendingDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.name, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text(
            '${AppDates.format(p.startDate)} – ${AppDates.format(p.endDate)}',
            style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                notStarted ? '$startsIn' : '${s.daysRemaining}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  notStarted ? context.s.daysUntilStarts(startsIn) : context.s.daysLeftLabel(s.daysRemaining),
                  style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(
                context.s.percentPassed((s.elapsedFraction * 100).round()),
                style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RoundedProgressBar(value: s.elapsedFraction, color: AppColors.green600),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatItem(
                  label: overspent ? context.s.overspent : context.s.spendableLeft,
                  value: Money.format(s.remainingCents.abs()),
                  valueColor: overspent ? AppColors.red : AppColors.ink,
                ),
              ),
              Expanded(
                child: StatItem(
                  label: context.s.dailyLimit,
                  value: Money.format(s.dailyLimitCents),
                  valueColor: AppColors.green700,
                ),
              ),
              Expanded(
                child: StatItem(label: context.s.weeklyLimit, value: Money.format(s.weeklyLimitCents)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.s.spentOfSpendable(Money.format(s.spentCents), Money.format(s.spendableCents)),
            style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600, height: 1.4),
          ),
          if (projectedSavingsCents != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.savings_outlined, size: 16, color: AppColors.green700),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.s.projectedSavingsEndOfSemester(
                        Money.format(projectedSavingsCents! < 0 ? 0 : projectedSavingsCents!, withDecimals: false)),
                    style: const TextStyle(fontSize: AppText.tiny, fontWeight: FontWeight.w700, color: AppColors.green800),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
