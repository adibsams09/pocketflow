import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Icons a student can pick for their own category.
const List<String> _customIcons = [
  'more_horiz',
  'restaurant',
  'shopping_cart',
  'directions_bus',
  'school',
  'menu_book',
  'laptop',
  'home',
  'wifi',
  'movie',
  'spa',
  'local_hospital',
  'savings',
  'work_outline',
];

/// Bottom sheet to create a custom category. Returns the new category.
Future<TransactionCategory?> showCategoryFormSheet(BuildContext context, {required String type}) {
  return showModalBottomSheet<TransactionCategory>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _CategoryForm(type: type),
  );
}

class _CategoryForm extends StatefulWidget {
  final String type;
  const _CategoryForm({required this.type});

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _icon = 'more_horiz';
  bool _isEssential = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<DashboardProvider>();
    final name = _nameController.text.trim();
    final exists = provider
        .categoriesOfType(widget.type)
        .any((c) => c.name.toLowerCase() == name.toLowerCase());
    if (exists) {
      setState(() => _errorMessage = context.s.categoryExists);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final category = await provider.createCustomCategory(
        name: name,
        type: widget.type,
        icon: _icon,
        isEssential: widget.type == 'expense' && _isEssential,
      );
      if (!mounted) return;
      Navigator.of(context).pop(category);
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
    final isExpense = widget.type == 'expense';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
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
              Text(
                isExpense ? context.s.newExpenseCategory : context.s.newIncomeCategory,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
              const SizedBox(height: 14),
              if (_errorMessage != null) ...[
                ErrorBanner(_errorMessage!),
                const SizedBox(height: 12),
              ],
              AppTextField(
                label: context.s.categoryName,
                controller: _nameController,
                hint: isExpense ? context.s.expenseCategoryExample : context.s.incomeCategoryExample,
                icon: Icons.label_outline,
                maxLength: 50,
                textCapitalization: TextCapitalization.words,
                enabled: !_isSaving,
                validator: (v) => Validators.requiredField(v, 'a name', max: 50),
              ),
              const SizedBox(height: 14),
              FieldLabel(context.s.icon),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in _customIcons)
                    GestureDetector(
                      onTap: _isSaving ? null : () => setState(() => _icon = name),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _icon == name ? AppColors.green100 : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _icon == name ? AppColors.green600 : AppColors.gray200,
                            width: 1.6,
                          ),
                        ),
                        child: Icon(categoryIcon(name), size: 19,
                            color: _icon == name ? AppColors.green700 : AppColors.gray600),
                      ),
                    ),
                ],
              ),
              if (isExpense) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _isEssential,
                  onChanged: _isSaving ? null : (v) => setState(() => _isEssential = v),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.s.essentialSpending,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  subtitle: Text(context.s.essentialSpendingSub,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                ),
              ],
              const SizedBox(height: 16),
              PrimaryButton(label: context.s.createCategory, onPressed: _save, isLoading: _isSaving),
            ],
          ),
        ),
      ),
    );
  }
}
