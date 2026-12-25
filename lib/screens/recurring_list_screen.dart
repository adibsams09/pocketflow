import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/recurring_transaction.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/pattern_detector.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';
import 'recurring_form_screen.dart';

/// All recurring items, plus suggestions detected from the records.
class RecurringListScreen extends StatelessWidget {
  const RecurringListScreen({super.key});

  Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
    try {
      await action();
      if (context.mounted) showAppSnackBar(context, done);
    } catch (e) {
      if (context.mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final items = provider.data?.recurring ?? const <RecurringTransaction>[];
    final suggestions = provider.visibleSuggestions;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.green700,
        foregroundColor: AppColors.onPrimary,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecurringFormScreen())),
        icon: const Icon(Icons.add),
        label: Text(context.s.newWord, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.recurringTransactions),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 96),
                children: [
                  if (suggestions.isNotEmpty) ...[
                    DashboardCard(
                      title: context.s.suggestedFromRecords,
                      icon: Icons.auto_awesome_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.s.suggestedFromRecordsInfo,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, height: 1.35),
                          ),
                          const SizedBox(height: 8),
                          for (final s in suggestions)
                            _SuggestionRow(
                              suggestion: s,
                              onAccept: () => _run(context, () => provider.acceptSuggestion(s),
                                  context.s.willBeRecordedMonthly(s.title)),
                              onDismiss: () => provider.dismissSuggestion(s),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (items.isEmpty)
                    DashboardCard(
                      title: context.s.yourRecurringItems,
                      icon: Icons.repeat,
                      child: EmptyStateContent(
                        icon: Icons.event_repeat_outlined,
                        title: context.s.nothingRecurring,
                        message: context.s.nothingRecurringHint,
                      ),
                    )
                  else
                    DashboardCard(
                      title: context.s.yourRecurringItems,
                      icon: Icons.repeat,
                      child: Column(
                        children: [
                          for (final r in items)
                            _RecurringRow(
                              item: r,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => RecurringFormScreen(existing: r))),
                              onToggle: (active) => _run(
                                context,
                                () => provider.setRecurringActive(r, active),
                                active ? context.s.itemResumed(r.title) : context.s.itemPaused(r.title),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringRow extends StatelessWidget {
  final RecurringTransaction item;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  const _RecurringRow({required this.item, required this.onTap, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final r = item;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: r.isActive ? AppColors.green50 : AppColors.gray100,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(categoryIcon(r.categoryIcon ?? 'more_horiz'), size: 18,
                  color: r.isActive ? AppColors.green700 : AppColors.gray500),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: r.isActive ? AppColors.ink : AppColors.gray500,
                      )),
                  const SizedBox(height: 2),
                  Text(
                    '${r.isExpense ? '−' : '+'}${Money.format(r.amountCents)} · ${frequencyLabel(r.frequency)}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
                  ),
                  Text(
                    r.isActive ? context.s.nextDate(AppDates.format(r.nextDueDate)) : context.s.paused,
                    style: TextStyle(
                      fontSize: 11,
                      color: r.isActive ? AppColors.green700 : AppColors.amber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Switch(value: r.isActive, onChanged: onToggle),
          ],
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  final RecurringSuggestion suggestion;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;
  const _SuggestionRow({required this.suggestion, required this.onAccept, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(11)),
            child: Icon(categoryIcon(s.categoryIcon), size: 18, color: AppColors.green800),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(context.s.aroundDayEachMonth(Money.format(s.amountCents), s.dayOfMonth),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
              ],
            ),
          ),
          IconButton(
            tooltip: context.s.notRecurring,
            icon: const Icon(Icons.close, size: 18, color: AppColors.gray500),
            onPressed: onDismiss,
          ),
          TextButton(
            onPressed: onAccept,
            child: Text(context.s.add, style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
