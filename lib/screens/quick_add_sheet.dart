import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/quick_entry.dart';
import '../widgets/form_fields.dart';
import 'transaction_form_screen.dart';

/// Quick Add: type the amount, tap a category, done.
/// Description and date are optional (today by default).
Future<void> showQuickAddSheet(BuildContext context, {bool isExpense = true}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _QuickAddSheet(initialIsExpense: isExpense),
  );
}

/// Records an expense from a shortcut straight away, with Undo.
Future<void> recordShortcut(BuildContext context, QuickShortcut s) async {
  final provider = context.read<DashboardProvider>();
  final messenger = ScaffoldMessenger.of(context);
  try {
    final id = await provider.addTransaction(
      type: 'expense',
      categoryId: s.categoryId,
      amountCents: s.amountCents,
      title: s.title,
      date: AppDates.today(),
    );
    showAppSnackBarOn(
      messenger,
      S.current.recordedShortcut(s.title, Money.format(s.amountCents)),
      actionLabel: id == null ? null : S.current.undo,
      onAction: id == null ? null : () => provider.deleteTransaction(id),
    );
  } catch (e) {
    showAppSnackBarOn(messenger, friendlyErrorMessage(e), isError: true);
  }
}

class _QuickAddSheet extends StatefulWidget {
  final bool initialIsExpense;
  const _QuickAddSheet({required this.initialIsExpense});

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  late bool _isExpense = widget.initialIsExpense;
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _categoryId;
  bool _categoryPicked = false; // true once the student taps a category
  bool _suggested = false;
  bool _showAll = false;
  bool _showDescription = false;
  DateTime _date = AppDates.today();
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    context.read<DashboardProvider>().ensureCategories().catchError((Object e) {
      if (mounted) setState(() => _error = friendlyErrorMessage(e));
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String get _type => _isExpense ? 'expense' : 'income';

  void _onDescriptionChanged(String text) {
    if (_categoryPicked) return;
    final provider = context.read<DashboardProvider>();
    final suggestion = suggestCategory(
      description: text,
      type: _type,
      categories: provider.categories,
      history: provider.data?.periodTransactions ?? const [],
    );
    setState(() {
      _categoryId = suggestion?.id ?? _categoryId;
      _suggested = suggestion != null;
    });
  }

  Future<void> _save(List<TransactionCategory> all) async {
    final amount = Money.parseInput(_amountController.text);
    if (amount == null || amount == 0) {
      setState(() => _error = context.s.enterAmountFirst);
      return;
    }
    if (amount > Money.maxInputCents) {
      setState(() => _error = context.s.amountTooLarge);
      return;
    }
    if (_categoryId == null) {
      setState(() => _error = context.s.tapACategory);
      return;
    }
    final category = all.firstWhere((c) => c.id == _categoryId);
    final title = _descriptionController.text.trim().isEmpty ? category.name : _descriptionController.text.trim();

    final provider = context.read<DashboardProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final id = await provider.addTransaction(
        type: _type,
        categoryId: category.id,
        amountCents: amount,
        title: title,
        date: _date,
      );
      navigator.pop();
      showAppSnackBarOn(
        messenger,
        S.current.quickSaved(_isExpense, Money.format(amount), category.name),
        actionLabel: id == null ? null : S.current.undo,
        onAction: id == null ? null : () => provider.deleteTransaction(id),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyErrorMessage(e);
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final all = provider.categoriesOfType(_type);
    final frequentIds = frequentCategoryIds(
      transactions: provider.data?.periodTransactions ?? const [],
      categories: all,
      type: _type,
    );
    var shown = _showAll ? all : all.where((c) => frequentIds.contains(c.id)).toList();
    if (!_showAll) {
      shown.sort((a, b) => frequentIds.indexOf(a.id).compareTo(frequentIds.indexOf(b.id)));
      // Keep a suggested/selected category visible even if it is not frequent.
      final selected = all.where((c) => c.id == _categoryId);
      if (selected.isNotEmpty && !shown.contains(selected.first)) shown = [selected.first, ...shown];
    }
    final today = AppDates.today();
    final yesterday = today.subtract(const Duration(days: 1));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottomInset),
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
            const SizedBox(height: 12),
            Row(
              children: [
                _TypePill(label: context.s.expense, selected: _isExpense, color: AppColors.red, onTap: () {
                  setState(() {
                    _isExpense = true;
                    _categoryId = null;
                    _categoryPicked = false;
                    _suggested = false;
                  });
                }),
                const SizedBox(width: 8),
                _TypePill(label: context.s.income, selected: !_isExpense, color: AppColors.green700, onTap: () {
                  setState(() {
                    _isExpense = false;
                    _categoryId = null;
                    _categoryPicked = false;
                    _suggested = false;
                  });
                }),
                const SizedBox(width: 4),
                // Flexible + FittedBox: on narrow phones (and with the longer
                // BM label "Borang penuh") the button shrinks instead of
                // overflowing the row.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      onPressed: () {
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        navigator.push(MaterialPageRoute(
                          builder: (_) => TransactionFormScreen(initialIsExpense: _isExpense),
                        ));
                      },
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.s.fullForm,
                          maxLines: 1,
                          style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('RM', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.gray500)),
                const SizedBox(width: 6),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _amountController,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.ink),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      hintStyle: TextStyle(color: AppColors.gray300),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(_error!, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.red, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in shown)
                  ChoiceChip(
                    avatar: Icon(categoryIcon(c.icon), size: 16,
                        color: _categoryId == c.id ? AppColors.onPrimary : AppColors.green700),
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    showCheckmark: false,
                    selectedColor: AppColors.green700,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(color: _categoryId == c.id ? AppColors.green700 : AppColors.gray300),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _categoryId == c.id ? AppColors.onPrimary : AppColors.ink,
                    ),
                    onSelected: _isSaving
                        ? null
                        : (_) => setState(() {
                              _categoryId = c.id;
                              _categoryPicked = true;
                              _suggested = false;
                            }),
                  ),
                if (all.length > shown.length || _showAll)
                  ActionChip(
                    label: Text(_showAll ? context.s.fewer : context.s.more),
                    backgroundColor: AppColors.limeBg,
                    side: const BorderSide(color: AppColors.green200),
                    labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.green800),
                    onPressed: () => setState(() => _showAll = !_showAll),
                  ),
              ],
            ),
            if (_suggested)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(context.s.categorySuggested,
                    style: const TextStyle(fontSize: 11, color: AppColors.green700)),
              ),
            const SizedBox(height: 10),
            if (_showDescription)
              TextField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 100,
                onChanged: _onDescriptionChanged,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: appInputDecoration(hint: context.s.descriptionExample, icon: Icons.short_text),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _showDescription = true),
                  icon: const Icon(Icons.add, size: 18, color: AppColors.green700),
                  label: Text(context.s.addDescriptionSuggests,
                      style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w600)),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                _DateChip(label: context.s.today, selected: _date == today, onTap: () => setState(() => _date = today)),
                _DateChip(
                    label: context.s.yesterday, selected: _date == yesterday, onTap: () => setState(() => _date = yesterday)),
                _DateChip(
                  label: _date != today && _date != yesterday ? AppDates.format(_date) : context.s.otherDate,
                  selected: _date != today && _date != yesterday,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: today,
                    );
                    if (picked != null && mounted) setState(() => _date = AppDates.dateOnly(picked));
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            PrimaryButton(label: context.s.save, onPressed: all.isEmpty ? null : () => _save(all), isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypePill({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? color : AppColors.gray300),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w700, color: selected ? AppColors.onPrimary : AppColors.gray700)),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _DateChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.green100,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.green600 : AppColors.gray300),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.green800 : AppColors.gray700,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
