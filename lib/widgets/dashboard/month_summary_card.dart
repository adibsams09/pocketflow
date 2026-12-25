import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// This month's income, expenses and difference (from transactions).
class MonthSummaryCard extends StatelessWidget {
  final PeriodTotals totals;

  /// Opens the full report (null = card is not tappable).
  final VoidCallback? onOpen;
  const MonthSummaryCard({super.key, required this.totals, this.onOpen});

  @override
  Widget build(BuildContext context) {
    final net = totals.netCents;
    return DashboardCard(
      title: 'This Month · ${AppDates.formatMonth(AppDates.today())}',
      icon: Icons.bar_chart_outlined,
      onTap: onOpen,
      tapHint: 'Full report',
      child: Row(
        children: [
          Expanded(
            child: StatItem(label: 'Income', value: Money.format(totals.incomeCents), valueColor: AppColors.green700),
          ),
          Expanded(
            child: StatItem(label: 'Expenses', value: Money.format(totals.expenseCents)),
          ),
          Expanded(
            child: StatItem(
              label: 'Difference',
              value: '${net < 0 ? '−' : '+'}${Money.format(net.abs())}',
              valueColor: net < 0 ? AppColors.red : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
