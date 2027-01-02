import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/dashboard/allowance_tracker_card.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import '../widgets/transaction_tile.dart';
import 'allowance_form_screen.dart';
import 'survival_detail_screen.dart';
import 'transaction_form_screen.dart';

/// The current allowance on a full screen: summary, what was spent in this
/// period, and past allowances.
class AllowanceDetailScreen extends StatefulWidget {
  const AllowanceDetailScreen({super.key});

  @override
  State<AllowanceDetailScreen> createState() => _AllowanceDetailScreenState();
}

class _AllowanceDetailScreenState extends State<AllowanceDetailScreen> {
  List<AllowancePeriod> _history = const [];
  bool _loading = true;
  int _seenVersion = -1;

  Future<void> _load() async {
    try {
      final items = await context.read<DashboardProvider>().fetchAllowanceHistory();
      if (mounted) setState(() => _history = items);
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _push(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> _delete(AllowancePeriod a) async {
    final deleteIncome = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteAllowanceDialog(allowance: a),
    );
    if (deleteIncome == null || !mounted || a.id == null) return;
    try {
      final turnedOff = await context.read<DashboardProvider>().deleteAllowance(a.id!, deleteIncome: deleteIncome);
      if (!mounted) return;
      showAppSnackBar(
        context,
        turnedOff
            ? context.s.allowanceDeletedAutoOff
            : context.s.allowanceDeleted,
      );
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    if (provider.dataVersion != _seenVersion) {
      _seenVersion = provider.dataVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
    final data = provider.data;
    final allowance = data?.allowance;
    final today = AppDates.today();
    final List<TransactionRecord> inPeriod = allowance == null
        ? const []
        : data!.periodTransactions.where((t) => AppDates.isWithin(t.date, allowance.receivedDate, today)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.allowance),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  AllowanceTrackerCard(
                    allowance: allowance,
                    summary: data?.allowanceSummary,
                    semester: data?.semesterSummary,
                    onSetUp: () => _push(const AllowanceFormScreen()),
                    onRecordNew: () => _push(const AllowanceFormScreen()),
                    onDetails: data?.survival == null ? null : () => _push(const SurvivalDetailScreen()),
                  ),
                  if (allowance != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: context.s.editAllowance,
                            onPressed: () => _push(AllowanceFormScreen(existing: allowance)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PrimaryButton(
                              label: context.s.recordNew, onPressed: () => _push(const AllowanceFormScreen())),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SectionTitle(context.s.inThisAllowancePeriod),
                    const SizedBox(height: 8),
                    if (inPeriod.isEmpty)
                      Text(context.s.nothingSinceAllowance, style: mutedText)
                    else
                      for (final t in inPeriod)
                        TransactionTile(
                          transaction: t,
                          subtitle: '${t.categoryName} · ${AppDates.formatShort(t.date)}',
                          onTap: () => _push(TransactionFormScreen(existing: t)),
                        ),
                  ],
                  const SizedBox(height: 24),
                  SectionTitle(context.s.allowanceHistory),
                  const SizedBox(height: 8),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_history.isEmpty)
                    Text(context.s.noAllowancesYet, style: mutedText)
                  else
                    for (final a in _history) _HistoryRow(a, onDelete: () => _delete(a)),
                  if (allowance != null) ...[
                    const SizedBox(height: 14),
                    DangerTextButton(label: context.s.deleteThisAllowance, onPressed: () => _delete(allowance)),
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

class _HistoryRow extends StatelessWidget {
  final AllowancePeriod a;
  final VoidCallback onDelete;
  const _HistoryRow(this.a, {required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final source = financialSourceFor(a.source);
    return NavRow(
      icon: source.icon,
      iconColor: AppColors.teal,
      title: source.label,
      subtitle: '${AppDates.formatShort(a.receivedDate)} – ${AppDates.format(a.nextAllowanceDate)}'
          '${a.autoRenew ? '\n${context.s.repeatsAutomatically}' : ''}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(Money.format(a.amountCents),
              style: const TextStyle(
                  fontSize: AppText.body,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  fontFeatures: AppText.tabular)),
          PopupMenuButton<String>(
            tooltip: context.s.moreTooltip,
            icon: const Icon(Icons.more_vert, size: 20, color: AppColors.gray600),
            onSelected: (_) => onDelete(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'delete', child: Text(context.s.delete, style: const TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks before deleting an allowance. Pops true/false = delete the linked
/// income record or not; null = cancelled.
class _DeleteAllowanceDialog extends StatefulWidget {
  final AllowancePeriod allowance;
  const _DeleteAllowanceDialog({required this.allowance});

  @override
  State<_DeleteAllowanceDialog> createState() => _DeleteAllowanceDialogState();
}

class _DeleteAllowanceDialogState extends State<_DeleteAllowanceDialog> {
  bool _deleteIncome = true;

  @override
  Widget build(BuildContext context) {
    final a = widget.allowance;
    final hasIncome = a.incomeTransactionId != null;
    return AppDialog(
      icon: Icons.delete_outline,
      color: AppColors.red,
      title: context.s.deleteThisAllowanceQ,
      buttons: [
        DangerButton(
            label: context.s.delete, onPressed: () => Navigator.of(context).pop(hasIncome && _deleteIncome)),
        QuietButton(label: context.s.cancel, onPressed: () => Navigator.of(context).pop()),
      ],
      children: [
        Text(keepAmounts(context.s.receivedOnDate(Money.format(a.amountCents), AppDates.format(a.receivedDate))),
            style: mutedText),
        if (hasIncome) ...[
          const SizedBox(height: 6),
          CheckboxListTile(
            value: _deleteIncome,
            onChanged: (v) => setState(() => _deleteIncome = v ?? true),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.gold,
            checkColor: AppColors.onPrimary,
            title: Text(
              keepAmounts(context.s.alsoDeleteIncome(Money.format(a.amountCents), AppDates.format(a.receivedDate))),
              style: const TextStyle(fontSize: AppText.body, color: AppColors.ink, height: 1.35),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(context.s.expensesNotDeleted, style: mutedText),
      ],
    );
  }
}
