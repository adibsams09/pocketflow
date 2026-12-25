import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/monthly_budget.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/budget_repository.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/budget_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/budget_cards.dart';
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

  /// Data access; tests pass fakes, the app uses the defaults.
  final BudgetRepository? budgets;
  final TransactionRepository? transactions;
  const BudgetScreen({super.key, this.onBack, this.budgets, this.transactions});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  late final _budgets = widget.budgets ?? BudgetRepository();
  late final _transactions = widget.transactions ?? TransactionRepository();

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

  void _explainWithoutBudget() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final s = dialogContext.s;
        const style = TextStyle(fontSize: AppText.body, color: AppColors.gray700, height: 1.45);
        return AppDialog(
          icon: Icons.help_outline,
          title: s.spendingWithoutBudget,
          buttons: [PrimaryButton(label: s.understood, onPressed: () => Navigator.of(dialogContext).pop())],
          children: [
            Text(s.withoutBudgetHelp1, style: style),
            const SizedBox(height: 10),
            Text(s.withoutBudgetHelp2, style: style),
            const SizedBox(height: 10),
            Text(s.withoutBudgetHelp3, style: style),
          ],
        );
      },
    );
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
                        style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: AppText.title,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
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
                  OverallBudgetCard(
                    status: overall.first,
                    monthPassed: _isCurrentMonth ? today.day / AppDates.lastOfMonth(today).day : null,
                    showAuto: autoOn && overall.first.budget.isAuto,
                    onTap: () => _editBudget(overall.first.budget),
                  ),
                if (_budgetList.isEmpty && !autoOn) ...[
                  const SizedBox(height: 10),
                  SecondaryButton(
                    label: context.s.copyBudgetsLastMonth,
                    onPressed: _isCopying ? null : _copyFromLastMonth,
                  ),
                ],
                const SizedBox(height: 20),
                // ---- Category budgets ----
                Row(
                  children: [
                    Expanded(
                      child: Text(context.s.categoryBudgetsTitle,
                          style: const TextStyle(
                              fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                    if (available.isNotEmpty && categoryStatuses.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                        icon: const Icon(Icons.add, size: 20),
                        label: Text(context.s.add,
                            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (categoryStatuses.isEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                    child: EmptyStateContent(
                      icon: Icons.pie_chart_outline,
                      title: context.s.noCategoryBudgets,
                      message: context.s.categoryBudgetsHint,
                      buttonLabel: context.s.addCategoryBudget,
                      onPressed: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                    ),
                  )
                else
                  for (final s in categoryStatuses)
                    CategoryBudgetRow(
                      status: s,
                      showAuto: autoOn && s.budget.isAuto,
                      onTap: () => _editBudget(s.budget),
                    ),
                if (unbudgeted.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: context.s.spendingWithoutBudget,
                    icon: Icons.help_outline,
                    onHelp: _explainWithoutBudget,
                    child: Column(
                      children: [
                        for (final e in (unbudgeted.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(unbudgetedNames[e.key] ?? context.s.otherCategory,
                                      style: const TextStyle(fontSize: AppText.small, color: AppColors.gray700)),
                                ),
                                Text(Money.format(e.value),
                                    style: const TextStyle(
                                        fontSize: AppText.small, fontWeight: FontWeight.w700, color: AppColors.ink)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                // ---- Automatic budget and savings (current month) ----
                if (_isCurrentMonth && dashboard.data != null) ...[
                  const SizedBox(height: 18),
                  AutoBudgetCard(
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
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
