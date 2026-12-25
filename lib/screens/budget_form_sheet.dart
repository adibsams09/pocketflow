import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/monthly_budget.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// What the student asked for when the sheet closed without saving.
enum BudgetSheetAction { delete, resetToAuto }

/// Bottom sheet to add or edit a monthly budget.
///  - [existing] set: edit its limit, or ask to delete it.
///  - [overall] true: the overall monthly limit.
///  - otherwise: a new category budget chosen from [availableCategories].
///  - [autoOn]: automatic budgets are on (Phase 5.1). An automatic budget
///    cannot be deleted (it would come back); saving a new amount makes it
///    the student's own. A student's own budget can be reset to automatic.
///
/// Returns the action when the student tapped "Delete budget" or "Reset to
/// automatic". The sheet only closes; the calling screen confirms and acts,
/// so no dialog is opened on top of the sheet.
Future<BudgetSheetAction?> showBudgetFormSheet(
  BuildContext context, {
  required DateTime month,
  MonthlyBudget? existing,
  bool overall = false,
  bool autoOn = false,
  List<TransactionCategory> availableCategories = const [],
}) {
  return showModalBottomSheet<BudgetSheetAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _BudgetForm(
      month: month,
      existing: existing,
      overall: overall,
      autoOn: autoOn,
      availableCategories: availableCategories,
    ),
  );
}

class _BudgetForm extends StatefulWidget {
  final DateTime month;
  final MonthlyBudget? existing;
  final bool overall;
  final bool autoOn;
  final List<TransactionCategory> availableCategories;

  const _BudgetForm({
    required this.month,
    required this.existing,
    required this.overall,
    required this.autoOn,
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final editing = widget.existing != null;
    final title = editing
        ? widget.existing!.displayName
        : (_isOverall ? context.s.overallMonthlyBudget : context.s.newCategoryBudget);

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
            if (editing && widget.autoOn) ...[
              InfoBox(widget.existing!.isAuto
                  ? context.s.budgetIsAutoInfo
                  : context.s.budgetIsManualInfo),
              const SizedBox(height: 12),
            ],
            if (_errorMessage != null) ...[
              ErrorBanner(_errorMessage!),
              const SizedBox(height: 12),
            ],
            if (!editing && !_isOverall) ...[
              AppDropdownField<String>(
                label: context.s.category,
                value: _categoryId,
                hint: widget.availableCategories.isEmpty ? context.s.allCategoriesHaveBudget : context.s.selectCategory,
                icon: Icons.category_outlined,
                items: [
                  for (final c in widget.availableCategories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: _isSaving ? null : (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? context.s.chooseCategory : null,
              ),
              const SizedBox(height: 14),
            ],
            MoneyField(label: context.s.monthlyLimit, controller: _amountController, enabled: !_isSaving),
            const SizedBox(height: 20),
            PrimaryButton(label: editing ? context.s.saveLimit : context.s.addBudget, onPressed: _save, isLoading: _isSaving),
            if (editing && widget.autoOn && !widget.existing!.isAuto) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(BudgetSheetAction.resetToAuto),
                icon: const Icon(Icons.autorenew, color: AppColors.green700, size: 19),
                label: Text(context.s.resetToAuto,
                    style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
              ),
            ],
            if (editing && !(widget.autoOn && widget.existing!.isAuto)) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(BudgetSheetAction.delete),
                icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 19),
                label: Text(context.s.deleteBudget, style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
