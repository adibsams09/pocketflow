import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/report_calculator.dart';
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import '../widgets/simple_bar_chart.dart';
import '../widgets/transaction_tile.dart';
import 'insights_detail_screen.dart';
import 'savings_goals_screen.dart';

/// Reports tab: monthly report from real records (replaces the prototype's
/// sample charts).
class ReportsScreen extends StatefulWidget {
  /// Another record source, used by tests only.
  final TransactionRepository? transactions;
  const ReportsScreen({super.key, this.transactions});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late final _repository = widget.transactions ?? TransactionRepository();
  DateTime _month = AppDates.firstOfMonth(AppDates.today());
  List<TransactionRecord> _items = const []; // the 6 months ending with _month
  bool _isLoading = true;
  String? _error;
  int _seenVersion = -1;

  static const _palette = [
    AppColors.gold,
    AppColors.teal,
    Color(0xFF9C86F8),
    AppColors.orange,
    Color(0xFF8FA6D8),
  ];

  Future<void> _load() async {
    final month = _month;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final from = DateTime(month.year, month.month - 5, 1);
      final items = await _repository.fetchBetween(from, AppDates.lastOfMonth(month));
      if (!mounted || month != _month) return;
      setState(() => _items = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(DateTime m) {
    setState(() {
      _month = m;
      _items = const [];
    });
    _load();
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
    final monthStart = AppDates.firstOfMonth(_month);
    final monthEnd = AppDates.lastOfMonth(_month);
    final totals = totalsBetween(_items, monthStart, monthEnd);
    final expenseCats = categoryTotals(_items, type: 'expense', from: monthStart, to: monthEnd);
    final incomeCats = categoryTotals(_items, type: 'income', from: monthStart, to: monthEnd);
    final days = dailyExpenses(_items, _month, today);
    final flows = monthlyFlows(_items, _month);
    final goals = dashboard.data?.goals ?? const <SavingsGoal>[];
    final saved = goals.fold<int>(0, (s, g) => s + g.savedCents);
    final target = goals.where((g) => !g.isCompleted).fold<int>(0, (s, g) => s + g.targetCents);
    final activeSaved = goals.where((g) => !g.isCompleted).fold<int>(0, (s, g) => s + g.savedCents);

    final overspent = totals.netCents < 0;
    final average = totals.expenseCents == 0 || days.isEmpty ? 0 : Money.divide(totals.expenseCents, days.length);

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
              ScreenTitle(context.s.navReports),
              const SizedBox(height: 8),
              MonthSelector(
                month: _month,
                onChanged: _changeMonth,
                canGoForward: _month.isBefore(AppDates.firstOfMonth(today)),
              ),
              const SizedBox(height: 8),
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              if (_isLoading && _items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                )
              else ...[
                // ---- Summary: what is left, then income and expenses ----
                GlowCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Figure(
                        label: overspent ? context.s.overspent : context.s.incomeMinusExpenses,
                        value: Money.format(totals.netCents.abs()),
                        size: AppText.figure,
                        color: overspent ? AppColors.red : AppColors.ink,
                      ),
                      if (!overspent) ...[
                        const SizedBox(height: 4),
                        Text(context.s.notSafeToSpendNote, style: mutedText),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Figure(
                                label: context.s.income,
                                value: Money.format(totals.incomeCents),
                                color: AppColors.teal),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Figure(label: context.s.expenses, value: Money.format(totals.expenseCents)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ---- Spending by category (Spending Insights opens from here) ----
                SectionTitle(
                  context.s.spendingByCategory,
                  actionLabel: context.s.insights,
                  onAction: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InsightsDetailScreen())),
                ),
                if (expenseCats.isEmpty)
                  Text(context.s.noExpensesThisMonth, style: mutedText)
                else
                  for (var i = 0; i < expenseCats.length; i++)
                    BarRow(
                      label: expenseCats[i].name,
                      amount: Money.format(expenseCats[i].cents),
                      value: expenseCats[i].percent / 100,
                      color: i < _palette.length ? _palette[i] : AppColors.outline,
                      trailing: '${expenseCats[i].percent.round()}%',
                    ),
                const SizedBox(height: 18),

                // ---- Daily spending ----
                SectionCard(
                  title: context.s.dailySpending,
                  child: days.isEmpty
                      ? Text(context.s.monthNotStarted, style: mutedText)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SimpleBarChart(
                              values: [for (final d in days) d.cents],
                              labels: [for (final d in days) '${d.day.day}'],
                              labelEvery: days.length > 10 ? 5 : 1,
                              color: AppColors.gold,
                              lineAt: average,
                              height: 110,
                            ),
                            const SizedBox(height: 10),
                            Text(context.s.averagePerDay(Money.format(average)), style: mutedText),
                          ],
                        ),
                ),
                const SizedBox(height: 18),

                // ---- Six months ----
                SectionCard(
                  title: context.s.incomeVsExpenses6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SimpleBarChart(
                        values: [for (final f in flows) f.incomeCents],
                        secondValues: [for (final f in flows) f.expenseCents],
                        labels: [for (final f in flows) AppDates.formatMonth(f.month).substring(0, 3)],
                        height: 110,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        children: [
                          ChartLegend(color: AppColors.teal, text: context.s.income),
                          ChartLegend(color: AppColors.gold, text: context.s.expenses),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // ---- Income sources ----
                SectionCard(
                  title: context.s.whereMoneyCameFrom,
                  child: incomeCats.isEmpty
                      ? Text(context.s.noIncomeThisMonth, style: mutedText)
                      : Column(
                          children: [
                            for (final c in incomeCats)
                              BarRow(
                                label: c.name,
                                amount: Money.format(c.cents),
                                value: c.percent / 100,
                                color: AppColors.teal,
                                trailing: '${c.percent.round()}%',
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 18),

                // ---- Savings ----
                SectionCard(
                  title: context.s.savingsProgress,
                  actionLabel: goals.isEmpty ? null : context.s.seeAll,
                  onAction: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsGoalsScreen())),
                  child: goals.isEmpty
                      ? Text(context.s.noSavingsGoalsYet, style: mutedText)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.s.savedInTotal(Money.format(saved)),
                                style: const TextStyle(
                                    fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
                            const SizedBox(height: 10),
                            RoundedProgressBar(
                                value: target == 0 ? 1.0 : activeSaved / target, color: AppColors.teal, height: 12),
                            const SizedBox(height: 8),
                            Text(
                              target == 0
                                  ? context.s.allGoalsCompleted
                                  : context.s.activeGoalsProgress(Money.format(activeSaved), Money.format(target)),
                              style: mutedText,
                            ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
