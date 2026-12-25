import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/finance_calculator.dart';
import '../utils/insights_calculator.dart';
import '../utils/money.dart';
import '../utils/projection.dart';
import '../widgets/dashboard/dashboard_card.dart' show RoundedProgressBar;
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import '../widgets/period_bar_chart.dart';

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

      String comparison;
      if (lastMonthToDate.expenseCount < minExpensesForInsight || lastMonthToDate.expenseCents == 0) {
        comparison = context.s.notEnoughLastMonth;
      } else {
        final change =
            ((thisMonth.expenseCents - lastMonthToDate.expenseCents) / lastMonthToDate.expenseCents * 100).round();
        comparison = change == 0
            ? context.s.sameAsLastMonth
            : context.s.comparedToLastMonth(change.abs(), change > 0, Money.format(lastMonthToDate.expenseCents));
      }

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!enoughData) ...[
            NoteBox(context.s.recordAtLeast(minExpensesForInsight, thisMonth.expenseCount)),
            const SizedBox(height: 14),
          ],
          GlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Figure(
                  label: '${context.s.spentSoFar} · ${AppDates.formatMonth(today)}',
                  value: Money.format(thisMonth.expenseCents),
                  size: AppText.figure,
                ),
                const SizedBox(height: 4),
                Text('${context.s.averagePerDayLabel} ${Money.format(average)}', style: mutedText),
                const Divider(height: 32),
                if (data.spendingGroups.isNotEmpty)
                  _Line(Icons.emoji_events_outlined,
                      context.s.highestGroup(data.spendingGroups.first.group.label, data.spendingGroups.first.percent.round(),
                          Money.format(data.spendingGroups.first.cents))),
                _Line(Icons.compare_arrows, comparison),
                if (data.insight != null) _Line(Icons.lightbulb_outline, data.insight!),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: context.s.needsVsWantsThisMonth,
            child: essentials.totalCents == 0
                ? Text(context.s.noExpensesThisMonthYet, style: mutedText)
                : SplitBar(
                    needsCents: essentials.essentialCents,
                    wantsCents: essentials.nonEssentialCents,
                    needsText:
                        '${context.s.needs} ${Money.format(essentials.essentialCents)} · ${essentials.essentialPercent.round()}%',
                    wantsText:
                        '${context.s.wants} ${Money.format(essentials.nonEssentialCents)} · ${essentials.nonEssentialPercent.round()}%',
                  ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: context.s.budgetPerformance,
            child: performance.total == 0
                ? Text(context.s.setBudgetsToSee, style: mutedText)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.s.withinLimit(performance.withinLimit, performance.total),
                        style: const TextStyle(fontSize: AppText.body, color: AppColors.ink),
                      ),
                      const SizedBox(height: 10),
                      RoundedProgressBar(
                        value: performance.withinLimit / performance.total,
                        color: performance.overLimit == 0 ? AppColors.teal : AppColors.orange,
                        height: 10,
                      ),
                      if (performance.overLimit > 0) ...[
                        const SizedBox(height: 14),
                        NoteBox(context.s.overTheLimit(performance.overLimit), kind: NoteKind.error),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: context.s.semesterSpendingTrend,
            child: plan == null
                ? Text(context.s.createPlanForTrend, style: mutedText)
                : trend.isEmpty
                    ? Text(context.s.semesterNotStarted, style: mutedText)
                    : PeriodBarChart(
                        values: [for (final m in trend) m.expenseCents],
                        labels: [for (final m in trend) AppDates.formatMonth(m.month).substring(0, 3)],
                        color: AppColors.gold,
                        showValues: true,
                        minBarWidth: 34,
                        height: 160,
                      ),
          ),
          if (data.spendingGroups.isNotEmpty) ...[
            const SizedBox(height: 18),
            SectionCard(
              title: context.s.byStudentCategory,
              child: Column(
                children: [
                  for (final g in data.spendingGroups)
                    BarRow(
                      label: g.group.label,
                      amount: Money.format(g.cents),
                      value: g.percent / 100,
                      color: g.group.color,
                      trailing: '${g.percent.round()}%',
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.spendingInsights, large: true),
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
          Icon(icon, size: 20, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: AppText.small, color: AppColors.gray700, height: 1.45))),
        ],
      ),
    );
  }
}
