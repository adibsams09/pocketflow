import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/monthly_budget.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// Bottom sheet to add, edit or delete a monthly budget.
///  - [existing] set: edit its limit or delete it.
///  - [overall] true: the overall monthly limit.
///  - otherwise: a new category budget chosen from [availableCategories].
Future<void> showBudgetFormSheet(
  BuildContext context, {
  required DateTime month,
  MonthlyBudget? existing,
  bool overall = false,
  List<TransactionCategory> availableCategories = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _BudgetForm(
      month: month,
      existing: existing,
      overall: overall,
      availableCategories: availableCategories,
    ),
  );
}

class _BudgetForm extends StatefulWidget {
  final DateTime month;
  final MonthlyBudget? existing;
  final bool overall;
  final List<TransactionCategory> availableCategories;

  const _BudgetForm({
    required this.month,
    required this.existing,
    required this.overall,
    required this.availableCategories,
  });

  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.limitCents),
  );
  String? _categoryId;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isOverall => widget.existing?.isOverall ?? widget.overall;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().saveBudget(
            id: widget.existing?.id,
            month: widget.month,
            categoryId: _isOverall ? null : (widget.existing?.categoryId ?? _categoryId),
            limitCents: Money.parseInput(_amountController.text)!,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete budget?',
      message: 'The limit for ${widget.existing!.displayName} in ${AppDates.formatMonth(widget.month)} will be removed. '
          'Your transactions are not affected.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _isSaving = true);
    try {
      await context.read<DashboardProvider>().deleteBudget(widget.existing!.id);
      if (!mounted) return;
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final editing = widget.existing != null;
    final title = editing
        ? widget.existing!.displayName
        : (_isOverall ? 'Overall monthly budget' : 'New category budget');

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
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 2),
            Text(AppDates.formatMonth(widget.month),
                style: const TextStyle(fontSize: 12.5, color: AppColors.gray600)),
            const SizedBox(height: 14),
            if (_errorMessage != null) ...[
              ErrorBanner(_errorMessage!),
              const SizedBox(height: 12),
            ],
            if (!editing && !_isOverall) ...[
              AppDropdownField<String>(
                label: 'Category',
                value: _categoryId,
                hint: widget.availableCategories.isEmpty ? 'All categories already have a budget' : 'Select category',
                icon: Icons.category_outlined,
                items: [
                  for (final c in widget.availableCategories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: _isSaving ? null : (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? 'Please choose a category.' : null,
              ),
              const SizedBox(height: 14),
            ],
            MoneyField(label: 'Monthly limit', controller: _amountController, enabled: !_isSaving),
            const SizedBox(height: 20),
            PrimaryButton(label: editing ? 'Save limit' : 'Add budget', onPressed: _save, isLoading: _isSaving),
            if (editing) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _isSaving ? null : _delete,
                icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 19),
                label: const Text('Delete budget', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
