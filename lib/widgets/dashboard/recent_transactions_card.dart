import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/transaction_record.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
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
    // Design A (25/12/2026): a flat list under a section title, no card.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.s.recentTransactions,
                  style: const TextStyle(fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            if (transactions.isNotEmpty)
              TextButton(
                onPressed: onSeeAll ?? onAdd,
                child: Text(onSeeAll != null ? context.s.seeAll : context.s.add,
                    style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        SizedBox(height: transactions.isEmpty ? 12 : 4),
        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
            child: EmptyStateContent(
              icon: Icons.receipt_outlined,
              title: context.s.noTransactionsYet,
              message: context.s.noTransactionsYetHint,
              buttonLabel: context.s.addTransaction,
              onPressed: onAdd,
            ),
          )
        else
          for (final t in transactions)
            TransactionTile(
              transaction: t,
              subtitle: '${t.categoryName} · ${AppDates.formatShort(t.date)}',
              onTap: onTapTransaction == null ? null : () => onTapTransaction!(t),
            ),
      ],
    );
  }
}
