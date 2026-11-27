import 'package:flutter/material.dart';

import '../../models/transaction_record.dart';
import '../../utils/date_utils.dart';
import '../transaction_tile.dart';
import 'dashboard_card.dart';

/// The five most recent income and expense records.
class RecentTransactionsCard extends StatelessWidget {
  final List<TransactionRecord> transactions;
  final VoidCallback onAdd;
  final ValueChanged<TransactionRecord>? onTapTransaction;
  final VoidCallback? onSeeAll;

  const RecentTransactionsCard({
    super.key,
    required this.transactions,
    required this.onAdd,
    this.onTapTransaction,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Recent Transactions',
      icon: Icons.receipt_long_outlined,
      actionLabel: transactions.isEmpty ? null : (onSeeAll != null ? 'See all' : 'Add'),
      onAction: onSeeAll ?? onAdd,
      child: transactions.isEmpty
          ? EmptyStateContent(
              icon: Icons.receipt_outlined,
              title: 'No transactions yet',
              message: 'Your latest income and expenses will appear here.',
              buttonLabel: 'Add transaction',
              onPressed: onAdd,
            )
          : Column(children: [
              for (final t in transactions)
                TransactionTile(
                  transaction: t,
                  subtitle: '${t.categoryName} · ${AppDates.formatShort(t.date)}',
                  onTap: onTapTransaction == null ? null : () => onTapTransaction!(t),
                ),
            ]),
    );
  }
}
