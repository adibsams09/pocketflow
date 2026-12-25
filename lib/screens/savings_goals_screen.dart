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
            ScreenHeader(context.s.savingsGoalsTitle),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 96),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: AppColors.primaryGradient),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.s.totalSavedCaps,
                            style: const TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6)),
                        const SizedBox(height: 4),
                        Text(Money.format(totalSaved),
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.white)),
                        const SizedBox(height: 10),
                        RoundedProgressBar(
                          value: totalTarget == 0 ? 0.0 : activeSaved / totalTarget,
                          color: AppColors.lime,
                          backgroundColor: AppColors.white20,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.s.goalsSummary(active.length, completed.length,
                              totalTarget == 0 ? null : context.s.activeGoalsProgress(Money.format(activeSaved), Money.format(totalTarget))),
                          style: const TextStyle(fontSize: 12, color: AppColors.heroMuted),
                        ),
                      ],
                    ),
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
      child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.gray600)),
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gray200),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: g.isCompleted ? AppColors.green100 : AppColors.limeBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(g.isCompleted ? Icons.check_circle_outline : savingsIconFor(g.templateKey),
                      color: AppColors.green800),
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
                      const SizedBox(height: 6),
                      RoundedProgressBar(value: g.progress, color: AppColors.green600, height: 7),
                      const SizedBox(height: 5),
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
