import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import '../charts.dart';
import 'dashboard_card.dart';

/// 3. Student Spending Insights — this month's spending by student group.
class SpendingInsightsCard extends StatelessWidget {
  final List<GroupTotal> groups;
  final String? insight;
  final int expenseCount;
  final VoidCallback onAddExpense;
  final VoidCallback? onDetails;

  const SpendingInsightsCard({
    super.key,
    required this.groups,
    required this.insight,
    required this.expenseCount,
    required this.onAddExpense,
    this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return DashboardCard(
        title: 'Spending Insights',
        icon: Icons.pie_chart_outline,
        child: EmptyStateContent(
          icon: Icons.receipt_long_outlined,
          title: 'No expenses this month yet',
          message: 'Record what you spend on food, transport and studies to see where your money goes.',
          buttonLabel: 'Add expense',
          onPressed: onAddExpense,
        ),
      );
    }

    final total = groups.fold<int>(0, (sum, g) => sum + g.cents);

    return DashboardCard(
      title: 'Spending Insights',
      icon: Icons.pie_chart_outline,
      actionLabel: onDetails == null ? null : 'Details',
      onAction: onDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DonutChart(
                      size: 104,
                      strokeWidth: 15,
                      data: [for (final g in groups) DonutSegment(value: g.cents.toDouble(), color: g.group.color)],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('This month', style: TextStyle(fontSize: 9.5, color: AppColors.gray600)),
                        FittedBox(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Text(Money.format(total, withDecimals: false),
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (final g in groups)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(color: g.group.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(g.group.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.ink, fontWeight: FontWeight.w600)),
                            ),
                            Text('${g.percent.round()}%',
                                style: const TextStyle(fontSize: 12, color: AppColors.gray600, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final g in groups.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(g.group.icon, size: 16, color: g.group.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(g.group.label, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
                  ),
                  Text(Money.format(g.cents),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline, size: 16, color: AppColors.green800),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    insight ??
                        'Add at least $minExpensesForInsight expenses this month to unlock insights '
                            '($expenseCount so far).',
                    style: const TextStyle(fontSize: 12, color: AppColors.green900, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
