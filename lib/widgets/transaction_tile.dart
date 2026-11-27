import 'package:flutter/material.dart';

import '../constants/category_icons.dart';
import '../models/transaction_record.dart';
import '../theme/app_colors.dart';
import '../utils/money.dart';

/// One income or expense row. Tap opens it for editing.
class TransactionTile extends StatelessWidget {
  final TransactionRecord transaction;
  final VoidCallback? onTap;
  final String? subtitle;

  const TransactionTile({super.key, required this.transaction, this.onTap, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final amount = '${t.isIncome ? '+' : '−'}${Money.format(t.amountCents)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: t.isIncome ? AppColors.green100 : AppColors.gray100,
                borderRadius: BorderRadius.circular(12),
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
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (t.isRecurring) ...[
                        const Icon(Icons.repeat, size: 12, color: AppColors.green600),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(subtitle ?? t.categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amount,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: t.isIncome ? AppColors.green700 : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Month switcher: ‹ Nov 2026 ›
class MonthSelector extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final bool canGoForward;

  const MonthSelector({super.key, required this.month, required this.onChanged, required this.canGoForward});

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left, color: AppColors.gray700),
            onPressed: () => onChanged(DateTime(month.year, month.month - 1, 1)),
          ),
          Expanded(
            child: Text(
              '${_months[month.month - 1]} ${month.year}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            icon: Icon(Icons.chevron_right, color: canGoForward ? AppColors.gray700 : AppColors.gray300),
            onPressed: canGoForward ? () => onChanged(DateTime(month.year, month.month + 1, 1)) : null,
          ),
        ],
      ),
    );
  }
}
