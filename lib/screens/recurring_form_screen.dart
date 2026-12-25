import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/recurring_transaction.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

/// Create or edit a recurring income/expense.
class RecurringFormScreen extends StatefulWidget {
  final RecurringTransaction? existing;
  const RecurringFormScreen({super.key, this.existing});

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _type = widget.existing?.type ?? 'expense';
  late String? _categoryId = widget.existing?.categoryId;
  late RecurringFrequency _frequency = widget.existing?.frequency ?? RecurringFrequency.monthly;
  late DateTime _date = widget.existing?.nextDueDate ?? AppDates.today();
  late final _amountController = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountCents),
  );
  late final _titleController = TextEditingController(text: widget.existing?.title ?? '');

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    context.read<DashboardProvider>().ensureCategories().catchError((Object e) {
      if (mounted) setState(() => _errorMessage = friendlyErrorMessage(e));
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<DashboardProvider>();
    final category = provider.categories.firstWhere((c) => c.id == _categoryId);
    final title = _titleController.text.trim().isEmpty ? category.name : _titleController.text.trim();

    // For a new item the chosen date is the first occurrence. When editing,
    // it is the next date; the start date stays (it fixes the day of month)
    // unless the new next date is earlier than it.
    final e = widget.existing;
    final start = e == null ? _date : (_date.isBefore(e.startDate) ? _date : e.startDate);

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await provider.saveRecurring(RecurringTransaction(
        id: e?.id,
        type: _type,
        categoryId: category.id,
        amountCents: Money.parseInput(_amountController.text)!,
        title: title,
        note: e?.note,
        frequency: _frequency,
        startDate: start,
        nextDueDate: _date,
        isActive: e?.isActive ?? true,
      ));
      if (!mounted) return;
      showAppSnackBar(context, context.s.recurringSaved);
      Navigator.of(context).pop();
    } catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(err));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.s.deleteRecurringQ,
      message: context.s.deleteRecurringMessage,
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _isSaving = true);
    try {
      await context.read<DashboardProvider>().deleteRecurring(widget.existing!.id!);
      if (!mounted) return;
      showAppSnackBar(context, context.s.recurringDeleted);
      Navigator.of(context).pop();
    } catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(err));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final categories = provider.categoriesOfType(_type);
    final today = AppDates.today();
    final selectedValid = categories.any((c) => c.id == _categoryId);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? context.s.editRecurring : context.s.newRecurring),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEditing) ...[
                        Text(context.s.recurringFormInfo, style: mutedText),
                        const SizedBox(height: 16),
                      ],
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      SegmentTrack(
                        labels: [context.s.expense, context.s.income],
                        selected: _type == 'expense' ? 0 : 1,
                        onChanged: (i) {
                          final type = i == 0 ? 'expense' : 'income';
                          if (_isSaving || type == _type) return;
                          setState(() {
                            _type = type;
                            _categoryId = null;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        // Rebuild the field when the type changes so the old value is cleared.
                        key: ValueKey('category-$_type'),
                        label: context.s.category,
                        value: selectedValid ? _categoryId : null,
                        hint: context.s.selectCategory,
                        items: [
                          for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: _isSaving ? null : (v) => setState(() => _categoryId = v),
                        validator: (v) => v == null ? context.s.chooseCategory : null,
                      ),
                      const SizedBox(height: 16),
                      MoneyField(label: context.s.amount, controller: _amountController, enabled: !_isSaving),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: context.s.description,
                        controller: _titleController,
                        hint: context.s.houseRentExample,
                        maxLength: 100,
                        enabled: !_isSaving,
                        validator: (v) => (v ?? '').length > 100 ? context.s.tooLong : null,
                      ),
                      const SizedBox(height: 16),
                      FieldLabel(context.s.repeats),
                      SegmentTrack(
                        labels: [context.s.everyWeek, context.s.everyMonth],
                        selected: _frequency == RecurringFrequency.weekly ? 0 : 1,
                        onChanged: (i) {
                          if (_isSaving) return;
                          setState(() => _frequency = i == 0 ? RecurringFrequency.weekly : RecurringFrequency.monthly);
                        },
                      ),
                      const SizedBox(height: 16),
                      AppDateField(
                        label: _isEditing ? context.s.nextDateLabel : context.s.firstDate,
                        value: _date,
                        firstDate: _isEditing ? today : DateTime(today.year - 1),
                        lastDate: DateTime(today.year + 2),
                        enabled: !_isSaving,
                        onChanged: (d) => setState(() => _date = d),
                      ),
                      if (!_isEditing && _date.isBefore(today))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            context.s.pastDatesRecorded,
                            style: mutedText,
                          ),
                        ),
                      const SizedBox(height: 24),
                      PrimaryButton(label: context.s.save, onPressed: _save, isLoading: _isSaving),
                      if (_isEditing) ...[
                        const SizedBox(height: 8),
                        DangerTextButton(label: context.s.deleteRecurring, onPressed: _isSaving ? null : _delete),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
