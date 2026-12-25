import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/quick_entry.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'transaction_form_screen.dart';

/// Quick Add: type the amount, tap a category, done.
/// Description and date are optional (today by default).
Future<void> showQuickAddSheet(BuildContext context, {bool isExpense = true}) {
  return showAppSheet<void>(
    context,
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

    return AppSheet(
      children: [
        SegmentTrack(
          labels: [context.s.expense, context.s.income],
          selected: _isExpense ? 0 : 1,
          onChanged: (i) => setState(() {
            _isExpense = i == 0;
            _categoryId = null;
            _categoryPicked = false;
            _suggested = false;
          }),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(_isExpense ? context.s.howMuchSpend : context.s.howMuchReceive, style: mutedText),
            ),
            QuietButton(
              label: context.s.fullForm,
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(MaterialPageRoute(
                  builder: (_) => TransactionFormScreen(initialIsExpense: _isExpense),
                ));
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        _AmountBox(
          controller: _amountController,
          hasError: _error != null,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        if (_error != null) ...[const SizedBox(height: 8), FieldError(_error!)],
        const SizedBox(height: 16),
        FieldLabel(context.s.category),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in shown)
              ChoicePill(
                icon: categoryIcon(c.icon),
                label: c.name,
                selected: _categoryId == c.id,
                onTap: _isSaving
                    ? null
                    : () => setState(() {
                          _categoryId = c.id;
                          _categoryPicked = true;
                          _suggested = false;
                        }),
              ),
            if (all.length > shown.length || _showAll)
              ChoicePill(
                label: _showAll ? context.s.fewer : context.s.more,
                selected: false,
                onTap: () => setState(() => _showAll = !_showAll),
              ),
          ],
        ),
        if (_suggested)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(context.s.categorySuggested, style: mutedText.copyWith(color: AppColors.teal)),
          ),
        if (_showDescription) ...[
          const SizedBox(height: 16),
          AppTextField(
            label: context.s.description,
            controller: _descriptionController,
            hint: context.s.descriptionExample,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            onChanged: _onDescriptionChanged,
          ),
          const SizedBox(height: 16),
        ] else
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: QuietButton(
                icon: Icons.add,
                label: context.s.addDescriptionSuggests,
                onPressed: () => setState(() => _showDescription = true),
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoicePill(
                label: context.s.today, selected: _date == today, onTap: () => setState(() => _date = today)),
            ChoicePill(
                label: context.s.yesterday,
                selected: _date == yesterday,
                onTap: () => setState(() => _date = yesterday)),
            ChoicePill(
              icon: Icons.calendar_today_outlined,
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
        const SizedBox(height: 24),
        PrimaryButton(label: context.s.save, onPressed: all.isEmpty ? null : () => _save(all), isLoading: _isSaving),
      ],
    );
  }
}

/// The large amount in a gold frame. Tapping anywhere in it starts typing.
class _AmountBox extends StatefulWidget {
  final TextEditingController controller;
  final bool hasError;
  final ValueChanged<String> onChanged;
  const _AmountBox({required this.controller, required this.hasError, required this.onChanged});

  @override
  State<_AmountBox> createState() => _AmountBoxState();
}

class _AmountBoxState extends State<_AmountBox> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const figure = TextStyle(
        fontSize: AppText.figure, fontWeight: FontWeight.w700, color: AppColors.ink, fontFeatures: AppText.tabular);
    return GestureDetector(
      onTap: _focus.requestFocus,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: widget.hasError ? AppColors.red : AppColors.gold, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('RM', style: figure.copyWith(color: AppColors.gray600)),
            const SizedBox(width: 10),
            Flexible(
              child: IntrinsicWidth(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: figure,
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: figure.copyWith(color: AppColors.gray500),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                  onChanged: widget.onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
