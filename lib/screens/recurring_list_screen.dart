import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/recurring_transaction.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/pattern_detector.dart';
import '../widgets/design_a.dart';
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
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecurringFormScreen())),
        icon: const Icon(Icons.add),
        label: Text(context.s.newWord),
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
                    SectionTitle(context.s.suggestedFromRecords),
                    const SizedBox(height: 4),
                    Text(context.s.suggestedFromRecordsInfo, style: mutedText),
                    const SizedBox(height: 12),
                    for (final s in suggestions)
                      _SuggestionCard(
                        suggestion: s,
                        onAccept: () =>
                            _run(context, () => provider.acceptSuggestion(s), context.s.willBeRecordedMonthly(s.title)),
                        onDismiss: () => provider.dismissSuggestion(s),
                      ),
                    const SizedBox(height: 10),
                  ],
                  if (items.isEmpty)
                    EmptyPage(
                      icon: Icons.event_repeat_outlined,
                      title: context.s.nothingRecurring,
                      message: context.s.nothingRecurringHint,
                    )
                  else ...[
                    SectionTitle(context.s.yourRecurringItems),
                    const SizedBox(height: 12),
                    for (final r in items)
                      _RecurringCard(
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card shared by a recurring item and a suggestion.
class _Card extends StatelessWidget {
  final VoidCallback? onTap;
  final List<Widget> children;
  const _Card({this.onTap, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  final RecurringTransaction item;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  const _RecurringCard({required this.item, required this.onTap, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final r = item;
    return _Card(
      onTap: onTap,
      children: [
        NavRow(
          icon: categoryIcon(r.categoryIcon ?? 'more_horiz'),
          iconColor: !r.isActive ? AppColors.gray500 : (r.isExpense ? AppColors.gold : AppColors.teal),
          title: r.title,
          subtitle: r.isActive ? context.s.nextDate(AppDates.format(r.nextDueDate)) : context.s.paused,
          subtitleColor: r.isActive ? null : AppColors.orange,
          trailing: Text(
            '${r.isExpense ? '−' : '+'}${Money.format(r.amountCents)}',
            style: TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              fontFeatures: AppText.tabular,
              color: !r.isActive ? AppColors.gray600 : (r.isExpense ? AppColors.ink : AppColors.teal),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(child: Text(frequencyLabel(r.frequency), style: mutedText)),
            Semantics(label: r.title, child: Switch(value: r.isActive, onChanged: onToggle)),
          ],
        ),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final RecurringSuggestion suggestion;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;
  const _SuggestionCard({required this.suggestion, required this.onAccept, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    return _Card(
      children: [
        NavRow(
          icon: categoryIcon(s.categoryIcon),
          title: s.title,
          subtitle: context.s.aroundDayEachMonth(Money.format(s.amountCents), s.dayOfMonth),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: SecondaryButton(label: context.s.notRecurring, onPressed: onDismiss)),
            const SizedBox(width: 12),
            Expanded(child: PrimaryButton(label: context.s.add, onPressed: onAccept)),
          ],
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
