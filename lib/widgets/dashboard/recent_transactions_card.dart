import 'package:flutter/material.dart';

import '../../constants/category_icons.dart';
import '../../models/transaction_record.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_utils.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// The five most recent income and expense records.
class RecentTransactionsCard extends StatelessWidget {
  final List<TransactionRecord> transactions;
  final VoidCallback onAdd;

  const RecentTransactionsCard({super.key, required this.transactions, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Recent Transactions',
      icon: Icons.receipt_long_outlined,
      actionLabel: transactions.isEmpty ? null : 'Add',
      onAction: onAdd,
      child: transactions.isEmpty
          ? EmptyStateContent(
              icon: Icons.receipt_outlined,
              title: 'No transactions yet',
              message: 'Your latest income and expenses will appear here.',
              buttonLabel: 'Add transaction',
              onPressed: onAdd,
            )
          : Column(children: [for (final t in transactions) _TransactionRow(t)]),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionRecord t;
  const _TransactionRow(this.t);

  @override
  Widget build(BuildContext context) {
    final amount = '${t.isIncome ? '+' : '−'}${Money.format(t.amountCents)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.isIncome ? AppColors.green100 : AppColors.gray100,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(categoryIcon(t.categoryIcon), size: 18,
                color: t.isIncome ? AppColors.green700 : AppColors.gray700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text('${t.categoryName} · ${AppDates.formatShort(t.date)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.gray600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: t.isIncome ? AppColors.green700 : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
