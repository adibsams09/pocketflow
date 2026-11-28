import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../models/monthly_budget.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/budget_repository.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../utils/budget_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';
import '../widgets/transaction_tile.dart';
import 'budget_form_sheet.dart';

/// Budget tab: overall monthly limit + category budgets with progress.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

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
        copied == 0 ? 'No budgets to copy from last month.' : 'Copied $copied ${copied == 1 ? 'budget' : 'budgets'}.',
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _isCopying = false);
    }
  }

  /// Opens a budget for editing; deletes it if the student asks to.
  Future<void> _editBudget(MonthlyBudget budget) async {
    final wantsDelete = await showBudgetFormSheet(context, month: _month, existing: budget);
    if (wantsDelete != true || !mounted) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete budget?',
      message: 'The limit for ${budget.displayName} in ${AppDates.formatMonth(_month)} will be removed. '
          'Your transactions are not affected.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<DashboardProvider>().deleteBudget(budget.id);
      if (!mounted) return;
      showAppSnackBar(context, 'Budget deleted.');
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
    final canGoForward = _month.isBefore(DateTime(today.year, today.month + 1, 1)); // allow next month
    final statuses = calculateBudgetStatuses(budgets: _budgetList, transactions: _monthTx, month: _month);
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
              const Text('Monthly Budget',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink)),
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
                    title: 'Overall limit',
                    icon: Icons.track_changes_outlined,
                    child: EmptyStateContent(
                      icon: Icons.flag_outlined,
                      title: 'Set a monthly spending limit',
                      message: 'MyBudget warns you at 80%, at 100% and when you go over.',
                      buttonLabel: 'Set monthly limit',
                      onPressed: () => showBudgetFormSheet(context, month: _month, overall: true),
                    ),
                  )
                else
                  _OverallCard(
                    status: overall.first,
                    onTap: () => _editBudget(overall.first.budget),
                  ),
                if (_budgetList.isEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isCopying ? null : _copyFromLastMonth,
                    icon: _isCopying
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green700))
                        : const Icon(Icons.content_copy_outlined, size: 17),
                    label: const Text('Copy budgets from last month', style: TextStyle(fontWeight: FontWeight.w700)),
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
                  title: 'Category budgets',
                  icon: Icons.category_outlined,
                  actionLabel: available.isEmpty ? null : 'Add',
                  onAction: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                  child: categoryStatuses.isEmpty
                      ? EmptyStateContent(
                          icon: Icons.pie_chart_outline,
                          title: 'No category budgets yet',
                          message: 'Set limits for food, transport, entertainment and more.',
                          buttonLabel: 'Add category budget',
                          onPressed: () => showBudgetFormSheet(context, month: _month, availableCategories: available),
                        )
                      : Column(
                          children: [
                            for (final s in categoryStatuses)
                              _CategoryBudgetRow(
                                status: s,
                                onTap: () => _editBudget(s.budget),
                              ),
                          ],
                        ),
                ),
                if (unbudgeted.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: 'Spending without a budget',
                    icon: Icons.help_outline,
                    child: Column(
                      children: [
                        for (final e in (unbudgeted.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(unbudgetedNames[e.key] ?? 'Other',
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
      return '${Money.format(-s.remainingCents)} over';
    case BudgetLevel.reached:
      return 'Fully used';
    case BudgetLevel.near:
    case BudgetLevel.ok:
      return '${Money.format(s.remainingCents)} left';
  }
}

class _OverallCard extends StatelessWidget {
  final BudgetStatus status;
  final VoidCallback onTap;
  const _OverallCard({required this.status, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = status;
    final over = s.level == BudgetLevel.exceeded;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.primaryGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text('OVERALL MONTHLY BUDGET',
                      style: TextStyle(
                          fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6)),
                ),
                Icon(Icons.edit_outlined, size: 17, color: AppColors.green100),
              ],
            ),
            const SizedBox(height: 10),
            Text(over ? 'Over by' : 'Left to spend',
                style: const TextStyle(fontSize: 12, color: AppColors.green100, fontWeight: FontWeight.w600)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Money.format(s.remainingCents.abs()),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: over ? const Color(0xFFFF8A80) : AppColors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
            RoundedProgressBar(
              value: s.percent / 100,
              color: s.level == BudgetLevel.ok
                  ? AppColors.lime
                  : (s.level == BudgetLevel.near ? const Color(0xFFFFC46B) : const Color(0xFFFF8A80)),
              backgroundColor: AppColors.white20,
            ),
            const SizedBox(height: 8),
            Text(
              '${Money.format(s.spentCents)} spent of ${Money.format(s.limitCents)} · ${s.percent.round()}%',
              style: const TextStyle(fontSize: 12, color: AppColors.green100, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBudgetRow extends StatelessWidget {
  final BudgetStatus status;
  final VoidCallback onTap;
  const _CategoryBudgetRow({required this.status, required this.onTap});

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
              decoration: BoxDecoration(color: AppColors.green50, borderRadius: BorderRadius.circular(11)),
              child: Icon(categoryIcon(s.budget.categoryIcon ?? 'more_horiz'), size: 18, color: AppColors.green700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(s.budget.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      ),
                      Text(budgetStatusText(s),
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  RoundedProgressBar(value: s.percent / 100, color: color, height: 7),
                  const SizedBox(height: 4),
                  Text('${Money.format(s.spentCents)} of ${Money.format(s.limitCents)} · ${s.percent.round()}%',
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
