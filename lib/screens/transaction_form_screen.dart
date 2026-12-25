import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/recurring_transaction.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/quick_entry.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'category_form_sheet.dart';

/// Add a new income/expense, or edit / delete an existing one.
/// When adding, the student can make it repeat weekly or monthly.
class TransactionFormScreen extends StatefulWidget {
  final bool initialIsExpense;
  final TransactionRecord? existing;
  const TransactionFormScreen({super.key, this.initialIsExpense = true, this.existing});

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _isExpense = widget.existing?.isExpense ?? widget.initialIsExpense;
  late String? _categoryId = widget.existing?.categoryId;
  late DateTime _date = widget.existing?.date ?? AppDates.today();
  late final _amountController = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountCents),
  );
  late final _titleController = TextEditingController(text: widget.existing?.title ?? '');
  late final _noteController = TextEditingController(text: widget.existing?.note ?? '');
  RecurringFrequency? _repeat;
  late bool _categoryPicked = widget.existing != null; // stop suggesting once chosen
  bool _suggested = false;

  bool get _isEditing => widget.existing != null;

  bool _loadingCategories = true;
  bool _isSaving = false;
  String? _errorMessage;
  String? _categoryError;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      await context.read<DashboardProvider>().ensureCategories();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setType(bool isExpense) {
    if (_isExpense == isExpense) return;
    setState(() {
      _isExpense = isExpense;
      _categoryId = null; // categories differ for income and expense
      _categoryError = null;
      _categoryPicked = false;
      _suggested = false;
    });
  }

  /// Suggests a category from the description until the student picks one.
  void _onTitleChanged(String text) {
    if (_categoryPicked) return;
    final provider = context.read<DashboardProvider>();
    final suggestion = suggestCategory(
      description: text,
      type: _isExpense ? 'expense' : 'income',
      categories: provider.categories,
      history: provider.data?.periodTransactions ?? const [],
    );
    if (suggestion == null) return;
    setState(() {
      _categoryId = suggestion.id;
      _categoryError = null;
      _suggested = true;
    });
  }

  Future<void> _save(List<TransactionCategory> categories) async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;
    setState(() => _categoryError = _categoryId == null ? context.s.chooseCategory : null);
    if (!formOk || _categoryId == null) return;

    final amount = Money.parseInput(_amountController.text)!;
    final category = categories.firstWhere((c) => c.id == _categoryId);
    final title = _titleController.text.trim().isEmpty ? category.name : _titleController.text.trim();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final provider = context.read<DashboardProvider>();
      final type = _isExpense ? 'expense' : 'income';
      String message;
      if (_isEditing) {
        await provider.updateTransaction(
          id: widget.existing!.id,
          type: type,
          categoryId: category.id,
          amountCents: amount,
          title: title,
          note: _noteController.text,
          date: _date,
        );
        message = S.current.transactionUpdated;
      } else {
        await provider.addTransaction(
          type: type,
          categoryId: category.id,
          amountCents: amount,
          title: title,
          note: _noteController.text,
          date: _date,
          repeat: _repeat,
        );
        message = _repeat == null
            ? S.current.transactionSaved(_isExpense, Money.format(amount))
            : S.current.savedRecurring(frequencyLabel(_repeat!).toLowerCase());
      }
      if (!mounted) return;
      showAppSnackBar(context, message);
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
      title: context.s.deleteTransactionQ,
      message: context.s.cannotBeUndone,
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().deleteTransaction(widget.existing!.id);
      if (!mounted) return;
      showAppSnackBar(context, context.s.transactionDeleted);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addCategory() async {
    final created = await showCategoryFormSheet(context, type: _isExpense ? 'expense' : 'income');
    if (created != null && mounted) {
      setState(() {
        _categoryId = created.id;
        _categoryError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final categories = provider.categoriesOfType(_isExpense ? 'expense' : 'income');
    final linkedToAllowance =
        _isEditing && provider.data?.allowance?.incomeTransactionId == widget.existing!.id;
    final fromRecurring = _isEditing && widget.existing!.isRecurring;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? context.s.editTransaction : context.s.addTransaction),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      if (linkedToAllowance) ...[
                        InfoBox(
                          context.s.linkedToAllowanceInfo,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (fromRecurring) ...[
                        InfoBox(
                          context.s.fromRecurringInfo,
                        ),
                        const SizedBox(height: 16),
                      ],
                      SegmentTrack(
                        labels: [context.s.expense, context.s.income],
                        selected: _isExpense ? 0 : 1,
                        onChanged: (i) {
                          if (!_isSaving) _setType(i == 0);
                        },
                      ),
                      const SizedBox(height: 16),
                      MoneyField(
                        label: _isExpense ? context.s.howMuchSpend : context.s.howMuchReceive,
                        controller: _amountController,
                        enabled: !_isSaving,
                        autofocus: !_isEditing,
                      ),
                      const SizedBox(height: 16),
                      FieldLabel(context.s.category),
                      if (_loadingCategories && categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                        )
                      else if (categories.isEmpty)
                        FieldError(context.s.noCategoriesFound)
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in categories)
                              ChoicePill(
                                icon: categoryIcon(c.icon),
                                label: c.name,
                                selected: _categoryId == c.id,
                                onTap: _isSaving
                                    ? null
                                    : () => setState(() {
                                          _categoryId = c.id;
                                          _categoryError = null;
                                          _categoryPicked = true;
                                          _suggested = false;
                                        }),
                              ),
                            ChoicePill(
                              icon: Icons.add,
                              label: context.s.newWord,
                              selected: false,
                              onTap: _isSaving ? null : _addCategory,
                            ),
                          ],
                        ),
                      if (_suggested)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(context.s.categorySuggested, style: mutedText.copyWith(color: AppColors.teal)),
                        ),
                      if (_categoryError != null)
                        Padding(padding: const EdgeInsets.only(top: 8), child: FieldError(_categoryError!)),
                      const SizedBox(height: 20),
                      AppTextField(
                        label: context.s.description,
                        controller: _titleController,
                        hint: context.s.descriptionExampleSuggests,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.sentences,
                        enabled: !_isSaving,
                        onChanged: _onTitleChanged,
                      ),
                      const SizedBox(height: 16),
                      AppDateField(
                        label: _repeat == null ? context.s.date : context.s.firstDate,
                        value: _date,
                        firstDate: DateTime(2020),
                        lastDate: _repeat == null
                            ? AppDates.today()
                            : DateTime(AppDates.today().year + 1, 12, 31),
                        enabled: !_isSaving,
                        onChanged: (d) => setState(() => _date = d),
                      ),
                      if (!_isEditing) ...[
                        const SizedBox(height: 16),
                        FieldLabel(context.s.repeat),
                        SegmentTrack(
                          labels: [context.s.once, context.s.everyWeek, context.s.everyMonth],
                          selected: switch (_repeat) {
                            null => 0,
                            RecurringFrequency.weekly => 1,
                            RecurringFrequency.monthly => 2,
                          },
                          onChanged: (i) {
                            if (_isSaving) return;
                            setState(() {
                              _repeat = [null, RecurringFrequency.weekly, RecurringFrequency.monthly][i];
                              if (_repeat == null && _date.isAfter(AppDates.today())) _date = AppDates.today();
                            });
                          },
                        ),
                        if (_repeat != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(context.s.recurringAutoInfo, style: mutedText),
                          ),
                      ],
                      const SizedBox(height: 16),
                      AppTextField(
                        label: context.s.note,
                        controller: _noteController,
                        hint: context.s.addNoteOptional,
                        maxLength: 500,
                        textCapitalization: TextCapitalization.sentences,
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: _isEditing ? context.s.saveChanges : context.s.saveTransaction,
                        isLoading: _isSaving,
                        onPressed: categories.isEmpty ? null : () => _save(categories),
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 8),
                        DangerTextButton(label: context.s.deleteTransaction, onPressed: _isSaving ? null : _delete),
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
