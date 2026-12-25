import 'package:flutter/material.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              // Design A: round leading icon, as in Material 3 list items.
              decoration: const BoxDecoration(
                color: AppColors.surfaceHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(categoryIcon(t.categoryIcon), size: 21,
                  color: t.isIncome ? AppColors.teal : AppColors.gold),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w500, color: AppColors.ink)),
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
                            style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600)),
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
                fontSize: AppText.body,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
                color: t.isIncome ? AppColors.teal : AppColors.ink,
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

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: context.s.previousMonth,
            icon: const Icon(Icons.chevron_left, color: AppColors.gray700),
            onPressed: () => onChanged(DateTime(month.year, month.month - 1, 1)),
          ),
          Expanded(
            child: Text(
              AppDates.formatMonthLong(month),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
          IconButton(
            tooltip: context.s.nextMonth,
            icon: Icon(Icons.chevron_right, color: canGoForward ? AppColors.gray700 : AppColors.gray300),
            onPressed: canGoForward ? () => onChanged(DateTime(month.year, month.month + 1, 1)) : null,
          ),
        ],
      ),
    );
  }
}
