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
  return showAppSheet<TransactionCategory>(
    context,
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
    final exists = provider.categoriesOfType(widget.type).any((c) => c.name.toLowerCase() == name.toLowerCase());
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
    final isExpense = widget.type == 'expense';

    return Form(
      key: _formKey,
      child: AppSheet(
        title: isExpense ? context.s.newExpenseCategory : context.s.newIncomeCategory,
        children: [
          if (_errorMessage != null) ...[
            ErrorBanner(_errorMessage!),
            const SizedBox(height: 12),
          ],
          AppTextField(
            label: context.s.categoryName,
            controller: _nameController,
            hint: isExpense ? context.s.expenseCategoryExample : context.s.incomeCategoryExample,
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
                Semantics(
                  button: true,
                  selected: _icon == name,
                  child: Material(
                    color: _icon == name ? AppColors.gold : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _isSaving ? null : () => setState(() => _icon = name),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(categoryIcon(name),
                            size: 22, color: _icon == name ? AppColors.onPrimary : AppColors.ink),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (isExpense) ...[
            const SizedBox(height: 12),
            SwitchRow(
              title: context.s.essentialSpending,
              subtitle: context.s.essentialSpendingSub,
              value: _isEssential,
              onChanged: _isSaving ? null : (v) => setState(() => _isEssential = v),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(label: context.s.createCategory, onPressed: _save, isLoading: _isSaving),
        ],
      ),
    );
  }
}
