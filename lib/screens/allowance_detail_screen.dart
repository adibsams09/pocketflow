import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/dashboard/allowance_tracker_card.dart';
import '../widgets/dashboard/dashboard_card.dart';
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
                    onSetUp: () => _push(const AllowanceFormScreen()),
                    onEdit: () => _push(AllowanceFormScreen(existing: allowance)),
                    onRecordNew: () => _push(const AllowanceFormScreen()),
                    onDetails: data?.survival == null ? null : () => _push(const SurvivalDetailScreen()),
                  ),
                  if (allowance != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: context.s.editAllowance,
                            onPressed: () => _push(AllowanceFormScreen(existing: allowance)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SecondaryButton(label: context.s.recordNew, onPressed: () => _push(const AllowanceFormScreen())),
                        ),
                      ],
                    ),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _delete(allowance),
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
                        label: Text(context.s.deleteThisAllowance,
                            style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DashboardCard(
                      title: context.s.inThisAllowancePeriod,
                      icon: Icons.receipt_long_outlined,
                      child: inPeriod.isEmpty
                          ? Text(context.s.nothingSinceAllowance,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                          : Column(
                              children: [
                                for (final t in inPeriod)
                                  TransactionTile(
                                    transaction: t,
                                    subtitle: '${t.categoryName} · ${AppDates.formatShort(t.date)}',
                                    onTap: () => _push(TransactionFormScreen(existing: t)),
                                  ),
                              ],
                            ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: context.s.allowanceHistory,
                    icon: Icons.history,
                    child: _loading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                          )
                        : _history.isEmpty
                            ? Text(context.s.noAllowancesYet,
                                style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                            : Column(children: [for (final a in _history) _HistoryRow(a, onDelete: () => _delete(a))]),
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

class _HistoryRow extends StatelessWidget {
  final AllowancePeriod a;
  final VoidCallback onDelete;
  const _HistoryRow(this.a, {required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final source = financialSourceFor(a.source);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.green50, borderRadius: BorderRadius.circular(11)),
            child: Icon(source.icon, size: 18, color: AppColors.green700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(source.label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text('${AppDates.format(a.receivedDate)} – ${AppDates.format(a.nextAllowanceDate)}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                if (a.autoRenew)
                  Text(context.s.repeatsAutomatically,
                      style: const TextStyle(fontSize: 11, color: AppColors.green700, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Text(Money.format(a.amountCents),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
          PopupMenuButton<String>(
            tooltip: context.s.moreTooltip,
            icon: const Icon(Icons.more_vert, size: 18, color: AppColors.gray500),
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
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(context.s.deleteThisAllowanceQ,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.receivedOnDate(Money.format(a.amountCents), AppDates.format(a.receivedDate)),
            style: const TextStyle(fontSize: 13.5, color: AppColors.gray700, height: 1.4),
          ),
          if (hasIncome) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _deleteIncome,
              onChanged: (v) => setState(() => _deleteIncome = v ?? true),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.green700,
              title: Text(
                context.s.alsoDeleteIncome(Money.format(a.amountCents), AppDates.format(a.receivedDate)),
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(context.s.expensesNotDeleted,
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray600, height: 1.4)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.s.cancel, style: const TextStyle(color: AppColors.gray700, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(hasIncome && _deleteIncome),
          child: Text(context.s.delete, style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
