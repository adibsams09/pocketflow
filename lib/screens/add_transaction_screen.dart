import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Records a new income or expense and saves it to Supabase.
/// (Editing, deleting and the full history come in Phase 3.)
class AddTransactionScreen extends StatefulWidget {
  final bool initialIsExpense;
  const AddTransactionScreen({super.key, this.initialIsExpense = true});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _isExpense = widget.initialIsExpense;
  String? _categoryId;
  DateTime _date = AppDates.today();
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();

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
    });
  }

  Future<void> _save(List<TransactionCategory> categories) async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;
    setState(() => _categoryError = _categoryId == null ? 'Please choose a category.' : null);
    if (!formOk || _categoryId == null) return;

    final amount = Money.parseInput(_amountController.text)!;
    final category = categories.firstWhere((c) => c.id == _categoryId);
    final title = _titleController.text.trim().isEmpty ? category.name : _titleController.text.trim();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await context.read<DashboardProvider>().addTransaction(
            type: _isExpense ? 'expense' : 'income',
            categoryId: category.id,
            amountCents: amount,
            title: title,
            note: _noteController.text,
            date: _date,
          );
      if (!mounted) return;
      showAppSnackBar(context, '${_isExpense ? 'Expense' : 'Income'} of ${Money.format(amount)} saved.');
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
    final provider = context.watch<DashboardProvider>();
    final categories = provider.categoriesOfType(_isExpense ? 'expense' : 'income');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader('Add transaction'),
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
                      _TypeToggle(isExpense: _isExpense, onChanged: _isSaving ? null : _setType),
                      const SizedBox(height: 22),
                      _AmountInput(controller: _amountController, enabled: !_isSaving, isExpense: _isExpense),
                      const SizedBox(height: 18),
                      const Text('Category',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
                      const SizedBox(height: 12),
                      if (_loadingCategories && categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                        )
                      else if (categories.isEmpty)
                        const Text(
                          'No categories found. Make sure the database migration has been run.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.red),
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
                                        }),
                              ),
                          ],
                        ),
                      if (_categoryError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(_categoryError!, style: const TextStyle(fontSize: 11.5, color: AppColors.red)),
                        ),
                      const SizedBox(height: 20),
                      AppTextField(
                        label: 'Description',
                        controller: _titleController,
                        hint: 'e.g. Lunch at cafeteria (optional)',
                        icon: Icons.short_text,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.sentences,
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: 14),
                      AppDateField(
                        label: 'Date',
                        value: _date,
                        firstDate: DateTime(2020),
                        lastDate: AppDates.today(),
                        enabled: !_isSaving,
                        onChanged: (d) => setState(() => _date = d),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Note',
                        controller: _noteController,
                        hint: 'Add a note (optional)',
                        icon: Icons.edit_note_outlined,
                        maxLength: 500,
                        textCapitalization: TextCapitalization.sentences,
                        enabled: !_isSaving,
                      ),
                      const SizedBox(height: 26),
                      PrimaryButton(
                        label: 'Save transaction',
                        isLoading: _isSaving,
                        onPressed: categories.isEmpty ? null : () => _save(categories),
                      ),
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
                color: selected ? AppColors.white : AppColors.gray600,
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
          option('Income', false, AppColors.green700),
          option('Expense', true, AppColors.red),
        ],
      ),
    );
  }
}

class _AmountInput extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final bool isExpense;
  const _AmountInput({required this.controller, required this.enabled, required this.isExpense});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Text(
            isExpense ? 'How much did you spend?' : 'How much did you receive?',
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
                  autofocus: true,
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
                color: selected ? AppColors.green100 : AppColors.white,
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
