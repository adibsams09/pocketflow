import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/report_calculator.dart';
import '../widgets/charts.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';
import '../widgets/simple_bar_chart.dart';
import '../widgets/transaction_tile.dart';
import 'insights_detail_screen.dart';
import 'savings_goals_screen.dart';

/// Reports tab: monthly report from real records (replaces the prototype's
/// sample charts).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _repository = TransactionRepository();
  DateTime _month = AppDates.firstOfMonth(AppDates.today());
  List<TransactionRecord> _items = const []; // the 6 months ending with _month
  bool _isLoading = true;
  String? _error;
  int _seenVersion = -1;

  static const _palette = [
    AppColors.gold,
    AppColors.teal,
    AppColors.purple,
    AppColors.orange,
    Color(0xFFFF6B9A),
    Color(0xFF9BE15D),
    Color(0xFF5B9BFF),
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

    // Donut: top 6 categories + "Others".
    final top = expenseCats.take(6).toList();
    final rest = expenseCats.skip(6).fold<int>(0, (s, c) => s + c.cents);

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
              Text(context.s.navReports, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 12),
              MonthSelector(
                month: _month,
                onChanged: _changeMonth,
                canGoForward: _month.isBefore(AppDates.firstOfMonth(today)),
              ),
              const SizedBox(height: 14),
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
                // ---- Summary (design A: three flat tiles) ----
                Row(
                  children: [
                    Expanded(
                      child: _SummaryTile(
                          label: context.s.income, cents: totals.incomeCents, color: AppColors.teal),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryTile(
                          label: context.s.expenses, cents: totals.expenseCents, color: AppColors.ink),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryTile(
                        label: totals.netCents < 0 ? context.s.overspent : context.s.leftOver,
                        cents: totals.netCents.abs(),
                        color: totals.netCents < 0 ? AppColors.red : AppColors.gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ---- Spending by category ----
                DashboardCard(
                  title: context.s.spendingByCategory,
                  icon: Icons.pie_chart_outline,
                  // Spending Insights moved here from Home (21/12/2026).
                  actionLabel: context.s.insights,
                  onAction: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InsightsDetailScreen())),
                  child: expenseCats.isEmpty
                      ? Text(context.s.noExpensesThisMonth, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                      : Column(
                          children: [
                            Center(
                              child: DonutChart(
                                size: 170,
                                strokeWidth: 24,
                                data: [
                                  for (var i = 0; i < top.length; i++)
                                    DonutSegment(value: top[i].cents.toDouble(), color: _palette[i % _palette.length]),
                                  if (rest > 0) DonutSegment(value: rest.toDouble(), color: AppColors.gray300),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            for (var i = 0; i < expenseCats.length; i++)
                              _CategoryRow(
                                icon: categoryIcon(expenseCats[i].icon),
                                color: i < 6 ? _palette[i % _palette.length] : AppColors.gray300,
                                name: expenseCats[i].name,
                                cents: expenseCats[i].cents,
                                percent: expenseCats[i].percent,
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),

                // ---- Daily spending ----
                DashboardCard(
                  title: context.s.dailySpending,
                  icon: Icons.bar_chart,
                  child: days.isEmpty
                      ? Text(context.s.monthNotStarted,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SimpleBarChart(
                              values: [for (final d in days) d.cents],
                              labels: [for (final d in days) '${d.day.day}'],
                              labelEvery: days.length > 15 ? 5 : 1,
                              height: 120,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.s.averagePerDay(Money.format(totals.expenseCents == 0 ? 0 : Money.divide(totals.expenseCents, days.length))),
                              style: const TextStyle(fontSize: 12, color: AppColors.gray600),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),

                // ---- Six months ----
                DashboardCard(
                  title: context.s.incomeVsExpenses6,
                  icon: Icons.stacked_bar_chart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SimpleBarChart(
                        values: [for (final f in flows) f.incomeCents],
                        secondValues: [for (final f in flows) f.expenseCents],
                        labels: [for (final f in flows) AppDates.formatMonth(f.month).substring(0, 3)],
                        color: AppColors.green600,
                        secondColor: AppColors.amber,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _Legend(color: AppColors.green600, label: context.s.income),
                          const SizedBox(width: 16),
                          _Legend(color: AppColors.amber, label: context.s.expenses),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ---- Income sources ----
                DashboardCard(
                  title: context.s.whereMoneyCameFrom,
                  icon: Icons.account_balance_wallet_outlined,
                  child: incomeCats.isEmpty
                      ? Text(context.s.noIncomeThisMonth,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                      : Column(
                          children: [
                            for (final c in incomeCats)
                              _CategoryRow(
                                icon: categoryIcon(c.icon),
                                color: AppColors.green600,
                                name: c.name,
                                cents: c.cents,
                                percent: c.percent,
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),

                // ---- Savings ----
                DashboardCard(
                  title: context.s.savingsProgress,
                  icon: Icons.savings_outlined,
                  actionLabel: goals.isEmpty ? null : context.s.seeAll,
                  onAction: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsGoalsScreen())),
                  child: goals.isEmpty
                      ? Text(context.s.noSavingsGoalsYet, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.s.savedInTotal(Money.format(saved)),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            const SizedBox(height: 8),
                            RoundedProgressBar(value: target == 0 ? 1.0 : activeSaved / target, color: AppColors.green600),
                            const SizedBox(height: 6),
                            Text(
                              target == 0
                                  ? context.s.allGoalsCompleted
                                  : context.s.activeGoalsProgress(Money.format(activeSaved), Money.format(target)),
                              style: const TextStyle(fontSize: 12, color: AppColors.gray600),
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

class _CategoryRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String name;
  final int cents;
  final double percent;
  const _CategoryRow({
    required this.icon,
    required this.color,
    required this.name,
    required this.cents,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: AppColors.gray600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
          ),
          Text('${Money.format(cents)} · ${percent.round()}%',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.gray700)),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int cents;
  final Color color;
  const _SummaryTile({required this.label, required this.cents, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Money.format(cents),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}
