import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/savings_templates.dart';
import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'savings_goal_detail_screen.dart';
import 'savings_goal_form_screen.dart';

/// All savings goals: active first, then completed. Tap one for details.
class SavingsGoalsScreen extends StatelessWidget {
  const SavingsGoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final goals = data?.goals ?? const <SavingsGoal>[];
    final active = goals.where((g) => !g.isCompleted).toList();
    final completed = goals.where((g) => g.isCompleted).toList();
    final totalSaved = goals.fold<int>(0, (s, g) => s + g.savedCents);
    final totalTarget = active.fold<int>(0, (s, g) => s + g.targetCents);
    final activeSaved = active.fold<int>(0, (s, g) => s + g.savedCents);

    void open(SavingsGoal g) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => SavingsGoalDetailScreen(goalId: g.id)));

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.green700,
        foregroundColor: AppColors.onPrimary,
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsGoalFormScreen())),
        icon: const Icon(Icons.add),
        label: Text(context.s.newGoal, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.savingsGoalsTitle, large: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 96),
                children: [
                  // Design A: ring = progress of the active goals.
                  Center(
                    child: BigRing(
                      value: totalTarget == 0 ? 0.0 : activeSaved / totalTarget,
                      child: RingFigure(label: context.s.totalSavedLabel, figure: Money.format(totalSaved)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.s.goalsSummary(active.length, completed.length,
                        totalTarget == 0 ? null : context.s.activeGoalsProgress(Money.format(activeSaved), Money.format(totalTarget))),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.gray600, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  if (goals.isEmpty)
                    DashboardCard(
                      title: context.s.noGoalsYet,
                      icon: Icons.flag_outlined,
                      child: EmptyStateContent(
                        icon: Icons.savings_outlined,
                        title: context.s.startSaving,
                        message: context.s.startSavingHint,
                      ),
                    ),
                  if (active.isNotEmpty) ...[
                    _SectionLabel(context.s.activeLabel),
                    for (final g in active) _GoalTile(goal: g, onTap: () => open(g)),
                  ],
                  if (completed.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _SectionLabel(context.s.completedLabel),
                    for (final g in completed) _GoalTile(goal: g, onTap: () => open(g)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onTap;
  const _GoalTile({required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = goal;
    final percent = (g.progress * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                // Small ring around the goal's icon.
                BigRing(
                  size: 50,
                  strokeWidth: 4.5,
                  value: g.progress,
                  color: g.isCompleted ? AppColors.teal : AppColors.gold,
                  child: Icon(g.isCompleted ? Icons.check_rounded : savingsIconFor(g.templateKey),
                      size: 21, color: g.isCompleted ? AppColors.teal : AppColors.gold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(g.name,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                          ),
                          Text('$percent%',
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.green700)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.s.savedOfTarget(Money.format(g.savedCents), Money.format(g.targetCents),
                            g.targetDate == null ? null : AppDates.format(g.targetDate!)),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, color: AppColors.gray500),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
