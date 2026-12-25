import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/auto_budget.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// Lets the student choose how much to save each month, with PocketFlow's
/// suggestion and a warning when the amount is not reasonable.
Future<void> showSavingsTargetSheet(BuildContext context, AutoBudgetResult result) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _SavingsTargetForm(result: result),
  );
}

class _SavingsTargetForm extends StatefulWidget {
  final AutoBudgetResult result;
  const _SavingsTargetForm({required this.result});

  @override
  State<_SavingsTargetForm> createState() => _SavingsTargetFormState();
}

class _SavingsTargetFormState extends State<_SavingsTargetForm> {
  late final _controller = TextEditingController(
    text: Money.toInputText(widget.result.savingsTargetCents),
  );
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(int? cents) async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<DashboardProvider>().setSavingsTarget(cents);
      navigator.pop();
      showAppSnackBarOn(
        messenger,
        cents == null
            ? S.current.willSuggestSavings
            : S.current.savingsTargetSet(Money.format(cents, withDecimals: false)),
      );
    } catch (e) {
      if (mounted) setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final a = r.advice;
    final amount = Money.parseInput(_controller.text);
    final reasonable = amount == null || a.isReasonable(amount);
    final leftForSpending = amount == null ? null : r.moneyMonthlyCents - amount;
    const small = TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.gray300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(context.s.monthlySavingsTarget,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 8),
            Text(context.s.moneyPerMonth(Money.format(r.moneyMonthlyCents, withDecimals: false)), style: small),
            Text(
              context.s.essentialsAbout(Money.format(a.essentialsCents, withDecimals: false), a.essentialsFromRecords),
              style: small,
            ),
            const SizedBox(height: 10),
            InfoBox(
              context.s.suggestedAndReasonable(Money.format(a.suggestedCents, withDecimals: false), Money.format(a.maxReasonableCents, withDecimals: false)),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              ErrorBanner(_error!),
              const SizedBox(height: 12),
            ],
            MoneyField(
              label: context.s.iWantToSave,
              controller: _controller,
              enabled: !_isSaving,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            if (amount != null && !reasonable) ...[
              Text(
                context.s.leavesTooLittle(Money.format(leftForSpending! < 0 ? 0 : leftForSpending, withDecimals: false),
                    Money.format(a.essentialsCents, withDecimals: false), Money.format(a.maxReasonableCents, withDecimals: false)),
                style: const TextStyle(fontSize: 12.5, color: AppColors.amber, height: 1.4),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => setState(() => _controller.text = Money.toInputText(a.maxReasonableCents)),
                  child: Text(context.s.useInstead(Money.format(a.maxReasonableCents, withDecimals: false)),
                      style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
                ),
              ),
            ] else if (amount != null)
              Text(
                context.s.goodLeftForSpending(Money.format(leftForSpending!, withDecimals: false)),
                style: const TextStyle(fontSize: 12.5, color: AppColors.green700, height: 1.4),
              ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: reasonable ? context.s.saveMyTarget : context.s.saveAnyway,
              isLoading: _isSaving,
              onPressed: amount == null ? null : () => _save(amount),
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              label: context.s.followSuggestion(Money.format(a.suggestedCents, withDecimals: false)),
              onPressed: _isSaving ? null : () => _save(null),
            ),
          ],
        ),
      ),
    );
  }
}
