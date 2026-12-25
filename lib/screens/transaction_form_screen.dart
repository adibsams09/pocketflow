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
import '../utils/validators.dart';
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
                        const SizedBox(height: 14),
                      ],
                      if (linkedToAllowance) ...[
                        InfoBox(
                          context.s.linkedToAllowanceInfo,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (fromRecurring) ...[
                        InfoBox(
                          context.s.fromRecurringInfo,
                        ),
                        const SizedBox(height: 14),
                      ],
                      _TypeToggle(isExpense: _isExpense, onChanged: _isSaving ? null : _setType),
                      const SizedBox(height: 22),
                      _AmountInput(
                        controller: _amountController,
                        enabled: !_isSaving,
                        isExpense: _isExpense,
                        autofocus: !_isEditing,
                      ),
                      const SizedBox(height: 18),
                      Text(context.s.category,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
                      const SizedBox(height: 12),
                      if (_loadingCategories && categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                        )
                      else if (categories.isEmpty)
                        Text(
                          context.s.noCategoriesFound,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.red),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 14,
                          children: [
                            for (final c in categories)
                              _CategoryChip(
                                category: c,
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
                            _NewCategoryChip(onTap: _isSaving ? null : _addCategory),
                          ],
                        ),
                      if (_suggested)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(context.s.categorySuggested,
                              style: const TextStyle(fontSize: 11, color: AppColors.green700)),
                        ),
                      if (_categoryError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(_categoryError!, style: const TextStyle(fontSize: 11.5, color: AppColors.red)),
                        ),
                      const SizedBox(height: 20),
                      AppTextField(
                        label: context.s.description,
                        controller: _titleController,
                        hint: context.s.descriptionExampleSuggests,
                        icon: Icons.short_text,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.sentences,
                        enabled: !_isSaving,
                        onChanged: _onTitleChanged,
                      ),
                      const SizedBox(height: 14),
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
                        const SizedBox(height: 14),
                        FieldLabel(context.s.repeat),
                        Wrap(
                          spacing: 8,
                          children: [
                            _RepeatChip(
                              label: context.s.once,
                              selected: _repeat == null,
                              onTap: _isSaving ? null : () => setState(() {
                                _repeat = null;
                                if (_date.isAfter(AppDates.today())) _date = AppDates.today();
                              }),
                            ),
                            _RepeatChip(
                              label: context.s.everyWeek,
                              selected: _repeat == RecurringFrequency.weekly,
                              onTap: _isSaving ? null : () => setState(() => _repeat = RecurringFrequency.weekly),
                            ),
                            _RepeatChip(
                              label: context.s.everyMonth,
                              selected: _repeat == RecurringFrequency.monthly,
                              onTap: _isSaving ? null : () => setState(() => _repeat = RecurringFrequency.monthly),
                            ),
                          ],
                        ),
                        if (_repeat != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              context.s.recurringAutoInfo,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, height: 1.35),
                            ),
                          ),
                      ],
                      const SizedBox(height: 6),
                      Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: EdgeInsets.zero,
                          maintainState: true,
                          initiallyExpanded: (widget.existing?.note ?? '').isNotEmpty,
                          title: Text(context.s.moreDetails,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.green700)),
                          children: [
                            AppTextField(
                              label: context.s.note,
                              controller: _noteController,
                              hint: context.s.addNoteOptional,
                              icon: Icons.edit_note_outlined,
                              maxLength: 500,
                              textCapitalization: TextCapitalization.sentences,
                              enabled: !_isSaving,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      PrimaryButton(
                        label: _isEditing ? context.s.saveChanges : context.s.saveTransaction,
                        isLoading: _isSaving,
                        onPressed: categories.isEmpty ? null : () => _save(categories),
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            onPressed: _isSaving ? null : _delete,
                            icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 19),
                            label: Text(context.s.deleteTransaction,
                                style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                          ),
                        ),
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

class _TypeToggle extends StatelessWidget {
  final bool isExpense;
  final ValueChanged<bool>? onChanged;
  const _TypeToggle({required this.isExpense, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool expense, Color activeColor) {
      final selected = isExpense == expense;
      return Expanded(
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(expense),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? activeColor : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.onPrimary : AppColors.gray600,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.gray200, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          option(context.s.income, false, AppColors.green700),
          option(context.s.expense, true, AppColors.red),
        ],
      ),
    );
  }
}

class _AmountInput extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final bool isExpense;
  final bool autofocus;
  const _AmountInput({
    required this.controller,
    required this.enabled,
    required this.isExpense,
    this.autofocus = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Text(
            isExpense ? context.s.howMuchSpend : context.s.howMuchReceive,
            style: const TextStyle(fontSize: 12, color: AppColors.gray600, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text('RM', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray500)),
              const SizedBox(width: 6),
              SizedBox(
                width: 190,
                child: TextFormField(
                  controller: controller,
                  enabled: enabled,
                  autofocus: autofocus,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.amount(v),
                  style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.ink),
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    hintStyle: TextStyle(color: AppColors.gray300),
                    border: InputBorder.none,
                    isDense: true,
                    errorMaxLines: 2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final TransactionCategory category;
  final bool selected;
  final VoidCallback? onTap;
  const _CategoryChip({required this.category, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? AppColors.green100 : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: selected ? AppColors.green600 : AppColors.gray200, width: 1.6),
              ),
              child: Icon(categoryIcon(category.icon), size: 19, color: selected ? AppColors.green700 : AppColors.gray600),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? AppColors.green800 : AppColors.gray600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewCategoryChip extends StatelessWidget {
  final VoidCallback? onTap;
  const _NewCategoryChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.limeBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.green200, width: 1.6),
              ),
              child: const Icon(Icons.add, size: 20, color: AppColors.green700),
            ),
            const SizedBox(height: 6),
            Text(
              context.s.newWord,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.green800),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepeatChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _RepeatChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.green700,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.green700 : AppColors.gray300),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.onPrimary : AppColors.ink,
      ),
      onSelected: onTap == null ? null : (_) => onTap!(),
    );
  }
}
