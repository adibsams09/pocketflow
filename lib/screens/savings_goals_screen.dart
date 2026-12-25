import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/savings_templates.dart';
import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';
import '../utils/report_calculator.dart';
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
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

    void create() =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsGoalFormScreen()));
    void open(SavingsGoal g) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => SavingsGoalDetailScreen(goalId: g.id)));

    return Scaffold(
      backgroundColor: AppColors.background,
      // With no goals yet, the button is in the middle of the page instead.
      floatingActionButton: goals.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: create,
              icon: const Icon(Icons.add),
              label: Text(context.s.newGoal),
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
                  if (goals.isEmpty)
                    EmptyPage(
                      icon: Icons.savings_outlined,
                      title: context.s.startSaving,
                      message: context.s.startSavingHint,
                      action: PrimaryButton(label: context.s.newGoal, onPressed: create),
                    )
                  else ...[
                    Figure(
                        label: context.s.totalSavedLabel, value: Money.format(totalSaved), size: AppText.figure),
                    const SizedBox(height: 4),
                    Text(
                      context.s.goalsSummary(active.length, completed.length,
                          totalTarget == 0 ? null : context.s.activeGoalsProgress(Money.format(activeSaved), Money.format(totalTarget))),
                      style: mutedText,
                    ),
                  ],
                  if (active.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    SectionTitle(context.s.activeLabel),
                    const SizedBox(height: 10),
                    for (final g in active) _ActiveGoalCard(goal: g, onTap: () => open(g)),
                  ],
                  if (completed.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    SectionTitle(context.s.completedLabel),
                    const SizedBox(height: 4),
                    for (final g in completed) _CompletedGoalRow(goal: g, onTap: () => open(g)),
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

/// An active goal: name, percentage, bar and what to save each week.
class _ActiveGoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onTap;
  const _ActiveGoalCard({required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = goal;
    final weekly = weeklySavingNeeded(
        remainingCents: g.remainingCents, targetDate: g.targetDate, today: AppDates.today());
    final hint = [
      if (weekly != null) context.s.savePerWeek(Money.format(weekly)),
      if (g.targetDate != null) AppDates.format(g.targetDate!),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlowCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                RoundIcon(savingsIconFor(g.templateKey)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(g.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3)),
                ),
                const SizedBox(width: 10),
                Text('${(g.progress * 100).round()}%',
                    style: const TextStyle(
                        fontSize: AppText.section,
                        fontWeight: FontWeight.w700,
                        color: AppColors.gold,
                        fontFeatures: AppText.tabular)),
              ],
            ),
            const SizedBox(height: 14),
            RoundedProgressBar(value: g.progress, color: AppColors.gold, height: 12),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(Money.format(g.savedCents),
                    style: const TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        fontFeatures: AppText.tabular)),
                Text(context.s.ofAmount(Money.format(g.targetCents)), style: mutedText),
              ],
            ),
            if (hint.isNotEmpty) ...[
              const Divider(height: 24),
              Text(hint, style: mutedText),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompletedGoalRow extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onTap;
  const _CompletedGoalRow({required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            const RoundIcon(Icons.check_rounded, color: AppColors.teal),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: AppText.body, fontWeight: FontWeight.w500, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(
                    context.s.savedOfTarget(Money.format(goal.savedCents), Money.format(goal.targetCents), null),
                    style: mutedText,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.gray500),
          ],
        ),
      ),
    );
  }
}
