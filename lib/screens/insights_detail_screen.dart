import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/finance_calculator.dart';
import '../utils/insights_calculator.dart';
import '../utils/money.dart';
import '../utils/projection.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';

/// Student Spending Insights in detail, from the student's own records.
class InsightsDetailScreen extends StatelessWidget {
  const InsightsDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final today = AppDates.today();

    Widget body;
    if (data == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.green700));
    } else {
      final txs = data.periodTransactions;
      final monthStart = AppDates.firstOfMonth(today);
      final lastMonthStart = AppDates.firstOfPreviousMonth(today);
      final lastMonthSameDay = DateTime(lastMonthStart.year, lastMonthStart.month,
          today.day > AppDates.lastOfMonth(lastMonthStart).day ? AppDates.lastOfMonth(lastMonthStart).day : today.day);

      final thisMonth = data.thisMonth;
      final lastMonthToDate = totalsBetween(txs, lastMonthStart, lastMonthSameDay);
      final average = averageDailySpending(txs, today);
      final essentials = splitEssentials(txs, monthStart, today);
      final performance = budgetPerformance(data.budgetStatuses);
      final enoughData = thisMonth.expenseCount >= minExpensesForInsight;

      final plan = data.semesterPlan;
      final trend = plan == null
          ? const <MonthTotal>[]
          : monthlyTrend(txs, plan.startDate, today.isAfter(plan.endDate) ? plan.endDate : today);
      final trendMax = trend.fold<int>(0, (m, t) => t.expenseCents > m ? t.expenseCents : m);

      String comparison;
      if (lastMonthToDate.expenseCount < minExpensesForInsight || lastMonthToDate.expenseCents == 0) {
        comparison = 'Not enough records last month to compare yet.';
      } else {
        final change =
            ((thisMonth.expenseCents - lastMonthToDate.expenseCents) / lastMonthToDate.expenseCents * 100).round();
        comparison = change == 0
            ? 'You are spending the same as this time last month.'
            : 'You have spent ${change.abs()}% ${change > 0 ? 'more' : 'less'} than by this day last month '
                '(${Money.format(lastMonthToDate.expenseCents)}).';
      }

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!enoughData) ...[
            InfoBox(
              'Record at least $minExpensesForInsight expenses this month to unlock all insights '
              '(${thisMonth.expenseCount} so far). Numbers below use what you have recorded.',
            ),
            const SizedBox(height: 14),
          ],
          DashboardCard(
            title: AppDates.formatMonth(today),
            icon: Icons.insights_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: StatItem(label: 'Spent so far', value: Money.format(thisMonth.expenseCents))),
                    Expanded(
                        child: StatItem(
                            label: 'Average per day', value: Money.format(average), valueColor: AppColors.green700)),
                  ],
                ),
                const SizedBox(height: 12),
                if (data.spendingGroups.isNotEmpty)
                  _Line(Icons.emoji_events_outlined,
                      'Highest: ${data.spendingGroups.first.group.label} (${data.spendingGroups.first.percent.round()}%, '
                      '${Money.format(data.spendingGroups.first.cents)})'),
                _Line(Icons.compare_arrows, comparison),
                if (data.insight != null) _Line(Icons.lightbulb_outline, data.insight!),
              ],
            ),
          ),
          const SizedBox(height: 14),
          DashboardCard(
            title: 'Needs vs wants this month',
            icon: Icons.balance_outlined,
            child: essentials.totalCents == 0
                ? const Text('No expenses this month yet.', style: TextStyle(fontSize: 12.5, color: AppColors.gray600))
                : Column(
                    children: [
                      _Bar(label: 'Needs', cents: essentials.essentialCents, percent: essentials.essentialPercent,
                          color: AppColors.green600),
                      _Bar(label: 'Wants', cents: essentials.nonEssentialCents, percent: essentials.nonEssentialPercent,
                          color: AppColors.amber),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          DashboardCard(
            title: 'Budget performance',
            icon: Icons.track_changes_outlined,
            child: performance.total == 0
                ? const Text('Set budgets in the Budget tab to see how you are doing.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.gray600))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${performance.withinLimit} of ${performance.total} '
                        '${performance.total == 1 ? 'budget is' : 'budgets are'} within the limit',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
                      ),
                      const SizedBox(height: 8),
                      RoundedProgressBar(
                        value: performance.withinLimit / performance.total,
                        color: performance.overLimit == 0 ? AppColors.green600 : AppColors.amber,
                      ),
                      if (performance.overLimit > 0) ...[
                        const SizedBox(height: 6),
                        Text('${performance.overLimit} over the limit. Check the Budget tab for details.',
                            style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          DashboardCard(
            title: 'Semester spending trend',
            icon: Icons.show_chart,
            child: plan == null
                ? const Text('Create a semester plan on Home to see your spending month by month.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.gray600))
                : trend.isEmpty
                    ? const Text('The semester has not started yet.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.gray600))
                    : Column(
                        children: [
                          for (final m in trend)
                            _Bar(
                              label: AppDates.formatMonth(m.month),
                              cents: m.expenseCents,
                              percent: trendMax == 0 ? 0.0 : m.expenseCents / trendMax * 100,
                              color: AppColors.green700,
                              showPercent: false,
                            ),
                        ],
                      ),
          ),
          const SizedBox(height: 14),
          if (data.spendingGroups.isNotEmpty)
            DashboardCard(
              title: 'By student category',
              icon: Icons.pie_chart_outline,
              child: Column(
                children: [
                  for (final g in data.spendingGroups)
                    _Bar(label: g.group.label, cents: g.cents, percent: g.percent, color: g.group.color),
                ],
              ),
            ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader('Spending Insights'),
            Expanded(
              child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 32), child: body),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Line(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.green700),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4))),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final int cents;
  final double percent;
  final Color color;
  final bool showPercent;
  const _Bar({
    required this.label,
    required this.cents,
    required this.percent,
    required this.color,
    this.showPercent = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700))),
              Text(
                showPercent ? '${Money.format(cents)} · ${percent.round()}%' : Money.format(cents),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RoundedProgressBar(value: percent / 100, color: color, height: 7),
        ],
      ),
    );
  }
}
