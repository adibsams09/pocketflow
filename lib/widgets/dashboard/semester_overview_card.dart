import 'package:flutter/material.dart';

import '../../models/semester_plan.dart';
import '../../theme/app_colors.dart';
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

  const SemesterOverviewCard({
    super.key,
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
        title: 'Semester Overview',
        icon: Icons.calendar_month_outlined,
        child: EmptyStateContent(
          icon: Icons.event_note_outlined,
          title: 'Plan your semester',
          message: 'Enter your semester dates, funds and fixed costs to get a daily budget for the whole semester.',
          buttonLabel: 'Create semester plan',
          onPressed: onCreate,
        ),
      );
    }

    if (s.status == SemesterStatus.ended) {
      return DashboardCard(
        title: 'Semester Overview',
        icon: Icons.calendar_month_outlined,
        actionLabel: 'Edit',
        onAction: onEdit,
        child: EmptyStateContent(
          icon: Icons.celebration_outlined,
          title: '${p.name} has ended',
          message: 'It ended on ${AppDates.format(p.endDate)}. Create a plan for your next semester.',
          buttonLabel: 'Plan next semester',
          onPressed: onCreate,
        ),
      );
    }

    final notStarted = s.status == SemesterStatus.notStarted;
    final startsIn = AppDates.daysBetween(AppDates.today(), p.startDate);
    final overspent = s.remainingCents < 0;

    return DashboardCard(
      title: 'Semester Overview',
      icon: Icons.calendar_month_outlined,
      actionLabel: 'Edit',
      onAction: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.green900)),
          const SizedBox(height: 2),
          Text(
            '${AppDates.format(p.startDate)} – ${AppDates.format(p.endDate)}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                notStarted ? '$startsIn' : '${s.daysRemaining}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  notStarted
                      ? (startsIn == 1 ? 'day until it starts' : 'days until it starts')
                      : (s.daysRemaining == 1 ? 'day left' : 'days left'),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.gray600, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(
                '${(s.elapsedFraction * 100).round()}% passed',
                style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, fontWeight: FontWeight.w600),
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
                  label: overspent ? 'Overspent' : 'Spendable left',
                  value: Money.format(s.remainingCents.abs()),
                  valueColor: overspent ? AppColors.red : AppColors.ink,
                ),
              ),
              Expanded(
                child: StatItem(
                  label: 'Daily limit',
                  value: Money.format(s.dailyLimitCents),
                  valueColor: AppColors.green700,
                ),
              ),
              Expanded(
                child: StatItem(label: 'Weekly limit', value: Money.format(s.weeklyLimitCents)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Spent ${Money.format(s.spentCents)} of ${Money.format(s.spendableCents)} spendable '
            '(tuition and hostel fees are counted as fixed costs).',
            style: const TextStyle(fontSize: 11, color: AppColors.gray500, height: 1.35),
          ),
        ],
      ),
    );
  }
}
