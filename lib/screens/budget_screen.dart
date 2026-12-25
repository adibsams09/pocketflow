import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/monthly_budget.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/budget_repository.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/auto_budget.dart';
import '../utils/budget_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/dashboard/savings_target_card.dart';
import '../widgets/form_fields.dart';
import '../widgets/transaction_tile.dart';
import 'budget_form_sheet.dart';
import 'savings_target_sheet.dart';

/// Budget tab: overall monthly limit + category budgets with progress.
class BudgetScreen extends StatefulWidget {
  /// Shows a back arrow when the Budget tab was opened from a shortcut
  /// (e.g. Profile → Monthly budget). Null hides it.
  final VoidCallback? onBack;
  const BudgetScreen({super.key, this.onBack});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _budgets = BudgetRepository();
  final _transactions = TransactionRepository();

  DateTime _month = AppDates.firstOfMonth(AppDates.today());
  List<MonthlyBudget> _budgetList = const [];
  List<TransactionRecord> _monthTx = const [];
  bool _isLoading = true;
  bool _isCopying = false;
  bool _autoBusy = false;
  String? _error;
  int _seenVersion = -1;

  Future<void> _load() async {
    final month = _month;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _budgets.fetchForMonth(month),
        _transactions.fetchBetween(AppDates.firstOfMonth(month), AppDates.lastOfMonth(month)),
      ]);
      if (!mounted || month != _month) return;
      setState(() {
        _budgetList = results[0] as List<MonthlyBudget>;
        _monthTx = results[1] as List<TransactionRecord>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(DateTime m) {
    setState(() => _month = m);
    _load();
  }

  Future<void> _copyFromLastMonth() async {
    setState(() => _isCopying = true);
    try {
      final copied = await context.read<DashboardProvider>().copyBudgetsFromPreviousMonth(_month);
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.s.budgetsCopied(copied),
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _isCopying = false);
    }
  }

  /// Automatic budgets apply to the current month only.
  bool get _isCurrentMonth => _month == AppDates.firstOfMonth(AppDates.today());

  bool _autoOn(DashboardProvider p) => _isCurrentMonth && (p.data?.autoBudgetEnabled ?? false);

  Future<void> _runAuto(Future<void> Function(DashboardProvider p) action, String done) async {
    setState(() => _autoBusy = true);
    try {
      await action(context.read<DashboardProvider>());
      if (mounted) showAppSnackBar(context, done);
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _autoBusy = false);
    }
  }

  /// Opens a budget for editing; deletes it or resets it to automatic if
  /// the student asks to.
  Future<void> _editBudget(MonthlyBudget budget) async {
    final provider = context.read<DashboardProvider>();
    final action = await showBudgetFormSheet(context, month: _month, existing: budget, autoOn: _autoOn(provider));
    if (action == null || !mounted) return;
    if (action == BudgetSheetAction.resetToAuto) {
      await _runAuto((p) => p.resetBudgetToAuto(budget.id), context.s.budgetResetToAuto);
      return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: context.s.deleteBudgetQ,
      message: context.s.deleteBudgetMessage(budget.displayName, AppDates.formatMonth(_month)),
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<DashboardProvider>().deleteBudget(budget.id);
      if (!mounted) return;
      showAppSnackBar(context, context.s.budgetDeleted);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    if (dashboard.dataVersion != _seenVersion) {
      _seenVersion = dashboard.dataVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    final today = AppDates.today();
    final autoOn = _autoOn(dashboard);
    final manualCount = _budgetList.where((b) => !b.isAuto).length;
    final canGoForward = _month.isBefore(DateTime(today.year, today.month + 1, 1)); // allow next month
    final statuses = calculateBudgetStatuses(
      budgets: _budgetList,
      transactions: _monthTx,
      month: _month,
      excludeFromOverall: overallBudgetExcludedKeys(dashboard.data?.semesterPlan, _month),
    );
    final overall = statuses.where((s) => s.budget.isOverall).toList();
    final categoryStatuses = statuses.where((s) => !s.budget.isOverall).toList();

    final budgetedIds = _budgetList.map((b) => b.categoryId).whereType<String>().toSet();
    final available = dashboard.categoriesOfType('expense').where((c) => !budgetedIds.contains(c.id)).toList();

    // Spending in categories without a budget.
    final unbudgeted = <String, int>{};
    final unbudgetedNames = <String, String>{};
    for (final t in _monthTx) {
      if (!t.isExpense || budgetedIds.contains(t.categoryId)) continue;
      unbudgeted[t.categoryId] = (unbudgeted[t.categoryId] ?? 0) + t.amountCents;
      unbudgetedNames[t.categoryId] = t.categoryName;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.green700,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Row(
                children: [
                  if (widget.onBack != null) ...[
                    IconButton(
                      onPressed: widget.onBack,
                      tooltip: context.s.back,
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(context.s.monthlyBudgetTitle,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              MonthSelector(month: _month, onChanged: _changeMonth, canGoForward: canGoForward),
              const SizedBox(height: 14),
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              if (_isLoading && _budgetList.isEmpty && _monthTx.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                )
              else ...[
                // ---- Automatic budget (current month) ----
                if (_isCurrentMonth && dashboard.data != null) ...[
                  _AutoBudgetCard(
                    enabled: dashboard.data!.autoBudgetEnabled,
                    result: dashboard.data!.autoBudget,
                    manualCount: manualCount,
                    busy: _autoBusy,
                    onToggle: (v) => _runAuto(
                      (p) => p.setAutoBudgetEnabled(v),
                      v ? context.s.autoBudgetOn : context.s.autoBudgetOff,
                    ),
                    onResetAll: () => _runAuto(
                      (p) => p.resetMonthBudgetsToAuto(_month),
                      context.s.allBudgetsAutoAgain,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SavingsTargetCard(
                    result: dashboard.data!.autoBudget,
                    projection: dashboard.data!.savingsProjection,
                    onEdit: dashboard.data!.autoBudget == null
                        ? null
                        : () => showSavingsTargetSheet(context, dashboard.data!.autoBudget!),
                  ),
                  const SizedBox(height: 14),
                ],
                // ---- Overall ----
                if (overall.isEmpty)
                  DashboardCard(
                    title: context.s.overallLimit,
                    icon: Icons.track_changes_outlined,
                    child: EmptyStateContent(
                      icon: Icons.flag_outlined,
                      title: context.s.setMonthlyLimitTitle,
                      message: context.s.warnsAt80,
                      buttonLabel: context.s.setMonthlyLimit,
                      onPressed: () => showBudgetFormSheet(context, month: _month, overall: true),
                    ),
                  )
                else
                  _OverallCard(
                    status: overall.first,
                    showAuto: autoOn && overall.first.budget.isAuto,
                    onTap: () => _editBudget(overall.first.budget),
                  ),
                if (_budgetList.isEmpty && !autoOn) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isCopying ? null : _copyFromLastMonth,
                    icon: _isCopying
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green700))
                        : const Icon(Icons.content_copy_outlined, size: 17),
                    label: Text(context.s.copyBudgetsLastMonth, style: const TextStyle(fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.green800,
                      side: const BorderSide(color: AppColors.green600),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                // ---- Category budgets ----
                DashboardCard(
                  title: context.s.categoryBudgetsOptional,
                  icon: Icons.category_outlined,
                  actionLabel: available.isEmpty ? null : context.s.add,
                  onAction: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                  child: categoryStatuses.isEmpty
                      ? EmptyStateContent(
                          icon: Icons.pie_chart_outline,
                          title: context.s.noCategoryBudgets,
                          message: context.s.categoryBudgetsHint,
                          buttonLabel: context.s.addCategoryBudget,
                          onPressed: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                        )
                      : Column(
                          children: [
                            for (final s in categoryStatuses)
                              _CategoryBudgetRow(
                                status: s,
                                showAuto: autoOn && s.budget.isAuto,
                                onTap: () => _editBudget(s.budget),
                              ),
                          ],
                        ),
                ),
                if (unbudgeted.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: context.s.spendingWithoutBudget,
                    icon: Icons.help_outline,
                    child: Column(
                      children: [
                        for (final e in (unbudgeted.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(unbudgetedNames[e.key] ?? context.s.otherCategory,
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
                                ),
                                Text(Money.format(e.value),
                                    style: const TextStyle(
                                        fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Color budgetColor(BudgetLevel level) {
  switch (level) {
    case BudgetLevel.ok:
      return AppColors.green600;
    case BudgetLevel.near:
      return AppColors.amber;
    case BudgetLevel.reached:
    case BudgetLevel.exceeded:
      return AppColors.red;
  }
}

String budgetStatusText(BudgetStatus s) {
  switch (s.level) {
    case BudgetLevel.exceeded:
      return S.current.amountOver(Money.format(-s.remainingCents));
    case BudgetLevel.reached:
      return S.current.fullyUsed;
    case BudgetLevel.near:
    case BudgetLevel.ok:
      return S.current.amountLeft(Money.format(s.remainingCents));
  }
}

/// Overall monthly budget in design A (25/12/2026): a big ring that fills
/// as the month's money is spent, the amount left in the middle. Tap to
/// edit, as before.
class _OverallCard extends StatelessWidget {
  final BudgetStatus status;
  final bool showAuto;
  final VoidCallback onTap;
  const _OverallCard({required this.status, required this.showAuto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = status;
    final over = s.level == BudgetLevel.exceeded;
    final color = s.level == BudgetLevel.ok ? AppColors.gold : budgetColor(s.level);
    return Semantics(
      button: true,
      label: '${context.s.overallMonthlyBudget}. ${over ? context.s.overBy : context.s.leftToSpend} '
          '${Money.format(s.remainingCents.abs())}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(context.s.overallMonthlyBudget,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  ),
                  if (showAuto) ...[
                    const _AutoChip(),
                    const SizedBox(width: 8),
                  ],
                  const Icon(Icons.edit_outlined, size: 19, color: AppColors.gray600),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 190,
                      height: 190,
                      child: CircularProgressIndicator(
                        value: (s.percent / 100).clamp(0.0, 1.0).toDouble(),
                        strokeWidth: 14,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.gray200,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(over ? context.s.overBy : context.s.leftToSpend,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, color: over ? AppColors.red : AppColors.gray600)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Money.format(s.remainingCents.abs()),
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: over ? AppColors.red : AppColors.white,
                              ),
                            ),
                          ),
                          Text('${s.percent.round()}%',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.s.spentOfLimit(Money.format(s.spentCents), Money.format(s.limitCents), s.percent.round()),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBudgetRow extends StatelessWidget {
  final BudgetStatus status;
  final bool showAuto;
  final VoidCallback onTap;
  const _CategoryBudgetRow({required this.status, required this.showAuto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = status;
    final color = budgetColor(s.level);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
              child: Icon(categoryIcon(s.budget.categoryIcon ?? 'more_horiz'), size: 18, color: AppColors.green700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(s.budget.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      ),
                      if (showAuto) ...[
                        const SizedBox(width: 6),
                        const _AutoChip(),
                      ],
                      const Spacer(),
                      Text(budgetStatusText(s),
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  RoundedProgressBar(value: s.percent / 100, color: color, height: 7),
                  const SizedBox(height: 4),
                  Text(context.s.amountOfLimit(Money.format(s.spentCents), Money.format(s.limitCents), s.percent.round()),
                      style: const TextStyle(fontSize: 11, color: AppColors.gray600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutoChip extends StatelessWidget {
  const _AutoChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.green100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(context.s.autoBadge,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: AppColors.green800,
          )),
    );
  }
}

/// Explains how this month's automatic budget was calculated, with the
/// on/off switch.
class _AutoBudgetCard extends StatelessWidget {
  final bool enabled;
  final AutoBudgetResult? result;
  final int manualCount;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onResetAll;

  const _AutoBudgetCard({
    required this.enabled,
    required this.result,
    required this.manualCount,
    required this.busy,
    required this.onToggle,
    required this.onResetAll,
  });

  Widget _line(String label, int cents, {bool bold = false, bool signed = true}) {
    final sign = !signed ? '' : (cents < 0 ? '− ' : '+ ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                  fontSize: bold ? 13.5 : 12.5,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                  color: bold ? AppColors.ink : AppColors.gray700,
                )),
          ),
          Text('$sign${Money.format(cents.abs())}',
              style: TextStyle(
                fontSize: bold ? 14 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                color: AppColors.ink,
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    const note = TextStyle(fontSize: 11.5, color: AppColors.gray600, height: 1.35);
    return DashboardCard(
      title: context.s.automaticBudget,
      icon: Icons.auto_awesome_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: enabled,
            onChanged: busy ? null : onToggle,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(context.s.calculateBudgetAuto,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
            subtitle: Text(context.s.autoBudgetFrom,
                style: note),
          ),
          if (enabled)
            if (r == null)
              Text(context.s.addAllowanceForBudget, style: note)
            else if (r.spendableCents == 0)
              Text(
                context.s.commitmentsUseAll,
                style: const TextStyle(fontSize: 12, color: AppColors.red, height: 1.35),
              )
            else ...[
            const SizedBox(height: 4),
            if (r.allowanceMonthlyCents != 0) _line(context.s.allowancePerMonth, r.allowanceMonthlyCents),
            if (r.semesterMonthlyCents != 0) _line(context.s.semesterPlanPerMonth, r.semesterMonthlyCents),
            if (r.extraIncomeCents > 0) _line(context.s.extraIncomeThisMonth, r.extraIncomeCents),
            if (r.savingsCents > 0) ...[
              _line(
                r.goalsExceedTarget
                    ? context.s.savingsForGoals
                    : (r.isCustomTarget ? context.s.savingsYourTarget : context.s.savingsSuggested),
                -r.savingsCents,
              ),
              if (r.goalSavings.isNotEmpty)
                Text(
                  '${context.s.goalsLabel}: ${[
                    for (final g in r.goalSavings) '${g.name} ${Money.format(g.monthlyCents, withDecimals: false)}'
                  ].join(' · ')}',
                  style: note,
                ),
            ],
            if (r.goalsCapped)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  context.s.goalsCapped(Money.format(r.goalSavingsNeededCents, withDecimals: false)),
                  style: const TextStyle(fontSize: 11.5, color: AppColors.amber, height: 1.35),
                ),
              ),
            const Divider(height: 18),
            _line(context.s.budgetForSpending, r.spendableCents, bold: true, signed: false),
            const SizedBox(height: 6),
            Text(
              context.s.overallLimitExplained,
              style: note,
            ),
            if (manualCount > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy ? null : onResetAll,
                  icon: const Icon(Icons.autorenew, size: 18, color: AppColors.green700),
                  label: Text(
                    context.s.resetAllToAuto(manualCount),
                    style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
