import 'package:flutter/material.dart';

import '../../constants/savings_templates.dart';
import '../../models/savings_goal.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_utils.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// 4. Student Savings Goals — up to three active goals.
class SavingsGoalsCard extends StatelessWidget {
  final List<SavingsGoal> goals;
  final VoidCallback onNewGoal;
  final ValueChanged<String> onUseTemplate;
  final ValueChanged<SavingsGoal> onAddMoney;

  /// Opens the full list of goals (null = card is not tappable).
  final VoidCallback? onSeeAll;

  /// Opens one goal's detail screen.
  final ValueChanged<SavingsGoal>? onOpenGoal;

  const SavingsGoalsCard({
    super.key,
    this.onSeeAll,
    this.onOpenGoal,
    required this.goals,
    required this.onNewGoal,
    required this.onUseTemplate,
    required this.onAddMoney,
  });

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) {
      return DashboardCard(
        title: 'Savings Goals',
        icon: Icons.savings_outlined,
        child: Column(
          children: [
            EmptyStateContent(
              icon: Icons.flag_outlined,
              title: 'Start saving for something',
              message: 'Pick a student goal below or create your own.',
              buttonLabel: 'New goal',
              onPressed: onNewGoal,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final t in savingsTemplates.take(4))
                  ActionChip(
                    avatar: Icon(t.icon, size: 15, color: AppColors.green700),
                    label: Text(t.name, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.gray300),
                    onPressed: () => onUseTemplate(t.key),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    final active = goals.where((g) => !g.isCompleted).toList();
    final completedCount = goals.length - active.length;
    final shown = active.take(3).toList();

    return DashboardCard(
      title: 'Savings Goals',
      icon: Icons.savings_outlined,
      actionLabel: 'New goal',
      onAction: onNewGoal,
      onTap: onSeeAll,
      tapHint: 'See all goals',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text('All your goals are completed. Well done! 🎉',
                  style: TextStyle(fontSize: 12.5, color: AppColors.green800, fontWeight: FontWeight.w700)),
            ),
          for (final g in shown)
            _GoalRow(
              goal: g,
              onAddMoney: () => onAddMoney(g),
              onTap: onOpenGoal == null ? null : () => onOpenGoal!(g),
            ),
          if (active.length > 3 || completedCount > 0)
            Text(
              [
                if (active.length > 3) '+${active.length - 3} more active',
                if (completedCount > 0) '$completedCount completed',
              ].join(' · '),
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
            ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onAddMoney;
  final VoidCallback? onTap;
  const _GoalRow({required this.goal, required this.onAddMoney, this.onTap});

  @override
  Widget build(BuildContext context) {
    final percent = (goal.progress * 100).round();
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(11)),
            child: Icon(savingsIconFor(goal.templateKey), size: 19, color: AppColors.green800),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(goal.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                    Text('$percent%',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.green700)),
                  ],
                ),
                const SizedBox(height: 5),
                RoundedProgressBar(value: goal.progress, color: AppColors.green600, height: 7),
                const SizedBox(height: 5),
                Text(
                  '${Money.format(goal.savedCents)} of ${Money.format(goal.targetCents)}'
                  '${goal.targetDate == null ? '' : ' · by ${AppDates.format(goal.targetDate!)}'}',
                  style: const TextStyle(fontSize: 11, color: AppColors.gray600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onAddMoney,
            tooltip: 'Add savings',
            icon: const Icon(Icons.add, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.green100,
              foregroundColor: AppColors.green800,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: row);
  }
}
