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
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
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
    final color = goal.isCompleted ? AppColors.teal : AppColors.gold;
    final today = AppDates.today();
    final weekly = weeklySavingNeeded(remainingCents: goal.remainingCents, targetDate: goal.targetDate, today: today);
    final daysLeft = goal.targetDate == null ? null : AppDates.daysBetween(today, goal.targetDate!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        GlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  RoundIcon(goal.isCompleted ? Icons.check_rounded : savingsIconFor(goal.templateKey), color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(Money.format(goal.savedCents),
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              fontFeatures: AppText.tabular)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${(goal.progress * 100).round()}%',
                      style: TextStyle(
                          fontSize: AppText.title,
                          fontWeight: FontWeight.w700,
                          color: color,
                          fontFeatures: AppText.tabular)),
                ],
              ),
              const SizedBox(height: 14),
              RoundedProgressBar(value: goal.progress, color: color, height: 16),
              const SizedBox(height: 10),
              Text('${context.s.savedLower} ${context.s.ofAmount(Money.format(goal.targetCents))}', style: mutedText),
              const Divider(height: 28),
              LineItem(context.s.stillToSave, Money.format(goal.remainingCents)),
              LineItem(context.s.targetDate,
                  goal.targetDate == null ? context.s.none : AppDates.format(goal.targetDate!)),
              const SizedBox(height: 8),
              Text(
                goal.isReached
                    ? context.s.goalReachedWellDone
                    : weekly != null
                        ? context.s.saveAboutWeekly(Money.format(weekly), daysLeft ?? 0)
                        : goal.targetDate == null
                            ? context.s.addTargetDateHint
                            : context.s.targetDatePassed,
                style: const TextStyle(fontSize: AppText.small, color: AppColors.ink, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: context.s.addSavings,
          onPressed: () => showSavingsContributionSheet(context, goal),
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: goal.isCompleted ? context.s.reopenGoal : context.s.markAsCompleted,
          onPressed: () => _run(
            () => context.read<DashboardProvider>().setSavingsGoalCompleted(goal, !goal.isCompleted),
            goal.isCompleted ? context.s.goalReopened : context.s.goalMarkedCompleted,
          ),
        ),
        const SizedBox(height: 24),
        SectionTitle(context.s.savingsHistory),
        const SizedBox(height: 6),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
          )
        else if (_history.isEmpty)
          Text(context.s.noSavingsAddedYet, style: mutedText)
        else
          for (final c in _history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const RoundIcon(Icons.savings_outlined, color: AppColors.teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Money.format(c.amountCents),
                            style: const TextStyle(
                                fontSize: AppText.body,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                                fontFeatures: AppText.tabular)),
                        const SizedBox(height: 2),
                        Text('${AppDates.format(c.date)}${c.note == null ? '' : ' · ${c.note}'}', style: mutedText),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.s.remove,
                    icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.gray600),
                    onPressed: () => _deleteContribution(goal, c),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 18),
        DangerTextButton(label: context.s.deleteGoal, onPressed: () => _deleteGoal(goal)),
      ],
    );
  }
}
