import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// Opens a bottom sheet to add money to a savings goal.
Future<void> showSavingsContributionSheet(BuildContext context, SavingsGoal goal) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _ContributionSheet(goal: goal),
  );
}

class _ContributionSheet extends StatefulWidget {
  final SavingsGoal goal;
  const _ContributionSheet({required this.goal});

  @override
  State<_ContributionSheet> createState() => _ContributionSheetState();
}

class _ContributionSheetState extends State<_ContributionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  DateTime _date = AppDates.today();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = Money.parseInput(_amountController.text)!;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().addSavingsContribution(
            goal: widget.goal,
            amountCents: amount,
            date: _date,
          );
      if (!mounted) return;
      final reached = widget.goal.savedCents + amount >= widget.goal.targetCents;
      showAppSnackBar(
        context,
        reached ? context.s.goalReachedParty : context.s.addedToGoal(Money.format(amount), widget.goal.name),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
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
            Text(context.s.addToGoal(goal.name),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 4),
            Text(
              context.s.savedOfToGo(Money.format(goal.savedCents), Money.format(goal.targetCents), Money.format(goal.remainingCents)),
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
            ),
            const SizedBox(height: 16),
            if (_errorMessage != null) ...[
              ErrorBanner(_errorMessage!),
              const SizedBox(height: 12),
            ],
            MoneyField(label: context.s.amount, controller: _amountController, enabled: !_isSaving),
            const SizedBox(height: 14),
            AppDateField(
              label: context.s.date,
              value: _date,
              firstDate: DateTime(2020),
              lastDate: AppDates.today(),
              enabled: !_isSaving,
              onChanged: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: context.s.addSavings, onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}
