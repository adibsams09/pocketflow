import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/savings_templates.dart';
import '../l10n/app_strings.dart';
import '../models/savings_contribution.dart';
import '../models/savings_goal.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/report_calculator.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'savings_contribution_sheet.dart';
import 'savings_goal_form_screen.dart';

/// One savings goal on a full screen: progress, plan, history, actions.
class SavingsGoalDetailScreen extends StatefulWidget {
  final String goalId;
  const SavingsGoalDetailScreen({super.key, required this.goalId});

  @override
  State<SavingsGoalDetailScreen> createState() => _SavingsGoalDetailScreenState();
}

class _SavingsGoalDetailScreenState extends State<SavingsGoalDetailScreen> {
  List<SavingsContribution> _history = const [];
  bool _loading = true;
  int _seenVersion = -1;

  Future<void> _load() async {
    try {
      final items = await context.read<DashboardProvider>().fetchContributions(widget.goalId);
      if (mounted) setState(() => _history = items);
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
      if (mounted) showAppSnackBar(context, done);
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  Future<void> _deleteGoal(SavingsGoal goal) async {
    final ok = await showConfirmDialog(
      context,
      title: context.s.deleteNamedPlainQ(goal.name),
      message: context.s.deleteGoalMessage(_history.length),
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    final provider = context.read<DashboardProvider>();
    try {
      await provider.deleteSavingsGoal(goal.id);
      navigator.pop();
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  Future<void> _deleteContribution(SavingsGoal goal, SavingsContribution c) async {
    final ok = await showConfirmDialog(
      context,
      title: context.s.removeSavingQ,
      message: context.s.removeSavingMessage(Money.format(c.amountCents), AppDates.format(c.date), goal.name),
      confirmLabel: context.s.remove,
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    await _run(() => context.read<DashboardProvider>().deleteContribution(goal, c), context.s.savingRemoved);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    if (provider.dataVersion != _seenVersion) {
      _seenVersion = provider.dataVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
    final matches = (provider.data?.goals ?? const <SavingsGoal>[]).where((g) => g.id == widget.goalId);
    final goal = matches.isEmpty ? null : matches.first;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: ScreenHeader(goal?.name ?? context.s.savingsGoal, large: true)),
                if (goal != null)
                  IconButton(
                    tooltip: context.s.editGoal,
                    icon: const Icon(Icons.edit_outlined, color: AppColors.gray700),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => SavingsGoalFormScreen(existing: goal))),
                  ),
              ],
            ),
            Expanded(
              child: goal == null
                  ? Center(child: Text(context.s.goalNoLongerExists))
                  : _content(goal),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(SavingsGoal goal) {
    final percent = goal.progress * 100;
    final today = AppDates.today();
    final weekly = weeklySavingNeeded(remainingCents: goal.remainingCents, targetDate: goal.targetDate, today: today);
    final daysLeft = goal.targetDate == null ? null : AppDates.daysBetween(today, goal.targetDate!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        // Design A: the ring on the background, percentage in a chip below.
        Center(
          child: BigRing(
            value: goal.progress,
            color: goal.isCompleted ? AppColors.teal : AppColors.gold,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(savingsIconFor(goal.templateKey),
                    size: 26, color: goal.isCompleted ? AppColors.teal : AppColors.gold),
                const SizedBox(height: 4),
                Text(Money.format(goal.savedCents),
                    style: const TextStyle(
                        fontFamily: AppFonts.display, fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.white)),
                Text(context.s.ofAmount(Money.format(goal.targetCents)),
                    style: const TextStyle(fontSize: 13, color: AppColors.gray600)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: RingChip(
            '${percent.round()}% ${goal.isCompleted ? context.s.completedLabel.toLowerCase() : context.s.savedLower}',
            icon: goal.isCompleted ? Icons.check_circle_outline : null,
            color: goal.isCompleted ? AppColors.teal : AppColors.gold,
            background: goal.isCompleted ? AppColors.surfaceHigh : AppColors.green100,
          ),
        ),
        const SizedBox(height: 14),
        DashboardCard(
          title: context.s.yourPlan,
          icon: Icons.event_note_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: StatItem(label: context.s.stillToSave, value: Money.format(goal.remainingCents))),
                  Expanded(
                    child: StatItem(
                      label: context.s.targetDate,
                      value: goal.targetDate == null ? context.s.none : AppDates.format(goal.targetDate!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                goal.isReached
                    ? context.s.goalReachedWellDone
                    : weekly != null
                        ? context.s.saveAboutWeekly(Money.format(weekly), daysLeft ?? 0)
                        : goal.targetDate == null
                            ? context.s.addTargetDateHint
                            : context.s.targetDatePassed,
                style: const TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: context.s.addSavings,
                onPressed: () => showSavingsContributionSheet(context, goal),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () => _run(
                  () => context.read<DashboardProvider>().setSavingsGoalCompleted(goal, !goal.isCompleted),
                  goal.isCompleted ? context.s.goalReopened : context.s.goalMarkedCompleted,
                ),
                icon: Icon(goal.isCompleted ? Icons.replay : Icons.check_circle_outline, color: AppColors.green700),
                label: Text(goal.isCompleted ? context.s.reopenGoal : context.s.markAsCompleted,
                    style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () => _deleteGoal(goal),
                icon: const Icon(Icons.delete_outline, color: AppColors.red),
                label: Text(context.s.deleteGoal, style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DashboardCard(
          title: context.s.savingsHistory,
          icon: Icons.history,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                )
              : _history.isEmpty
                  ? Text(context.s.noSavingsAddedYet,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                  : Column(
                      children: [
                        for (final c in _history)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.add_circle_outline, size: 18, color: AppColors.green600),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${AppDates.format(c.date)}${c.note == null ? '' : ' · ${c.note}'}',
                                    style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
                                  ),
                                ),
                                Text(Money.format(c.amountCents),
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
                                IconButton(
                                  tooltip: context.s.remove,
                                  icon: const Icon(Icons.close, size: 17, color: AppColors.gray500),
                                  onPressed: () => _deleteContribution(goal, c),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
        ),
      ],
    );
  }
}
