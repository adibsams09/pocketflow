import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/shared_expense.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/shared_split.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

/// Shared Expense Calculator: split a bill with housemates or friends,
/// optionally record "my share" as an expense, and see past splits.
class SharedExpenseScreen extends StatefulWidget {
  const SharedExpenseScreen({super.key});

  @override
  State<SharedExpenseScreen> createState() => _SharedExpenseScreenState();
}

class _SharedExpenseScreenState extends State<SharedExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _totalController = TextEditingController();
  String _type = sharedExpenseTypes.first.key;
  int _people = 2;
  bool _saveMyShare = true;
  String? _categoryId;

  bool _isSaving = false;
  String? _errorMessage;

  List<SharedExpense> _history = const [];
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    context.read<DashboardProvider>().ensureCategories().then((_) {
      if (mounted) setState(() => _categoryId ??= _defaultCategoryId(_type));
    }).catchError((Object e) {
      if (mounted) setState(() => _errorMessage = friendlyErrorMessage(e));
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final items = await context.read<DashboardProvider>().fetchSharedExpenses();
      if (mounted) setState(() => _history = items);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  List<TransactionCategory> get _expenseCategories => context.read<DashboardProvider>().categoriesOfType('expense');

  String? _defaultCategoryId(String typeKey) {
    final key = sharedExpenseTypeFor(typeKey).categoryKey;
    final cats = _expenseCategories;
    for (final c in cats) {
      if (c.key == key) return c.id;
    }
    for (final c in cats) {
      if (c.key == 'other_expense') return c.id;
    }
    return cats.isEmpty ? null : cats.first.id;
  }

  SplitResult? get _split {
    final total = Money.parseInput(_totalController.text);
    if (total == null) return null;
    return splitEqually(total, _people);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final split = _split;
    if (split == null) {
      setState(() => _errorMessage = context.s.eachPersonAtLeast);
      return;
    }
    if (_saveMyShare && _categoryId == null) {
      setState(() => _errorMessage = context.s.chooseCategoryForShare);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().saveSharedExpense(
            description: _descriptionController.text.trim().isEmpty
                ? sharedExpenseTypeFor(_type).label
                : _descriptionController.text.trim(),
            expenseType: _type,
            totalCents: split.totalCents,
            participants: split.participants,
            shareCents: split.baseShareCents,
            myShareCategoryId: _saveMyShare ? _categoryId : null,
          );
      if (!mounted) return;
      showAppSnackBar(
        context,
        _saveMyShare
            ? context.s.shareSavedAsExpense(Money.format(split.baseShareCents))
            : context.s.calculationSaved,
      );
      _descriptionController.clear();
      _totalController.clear();
      setState(() => _people = 2);
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addShareLater(SharedExpense item) async {
    final categoryId = _defaultCategoryId(item.expenseType);
    if (categoryId == null) return;
    try {
      await context.read<DashboardProvider>().addMyShare(item, categoryId: categoryId);
      if (!mounted) return;
      showAppSnackBar(context, context.s.addedAsExpense(Money.format(item.shareCents)));
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  Future<void> _delete(SharedExpense item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.s.deleteSplitQ,
      message: item.isSavedAsExpense
          ? context.s.splitRemovedExpenseKept
          : context.s.splitRemoved,
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<DashboardProvider>().deleteSharedExpense(item.id);
      if (!mounted) return;
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<DashboardProvider>().categoriesOfType('expense');
    final split = _split;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.sharedExpenseCalculator),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(context.s.sharedExpenseInfo, style: mutedText),
                    const SizedBox(height: 16),
                    if (_errorMessage != null) ...[
                      ErrorBanner(_errorMessage!),
                      const SizedBox(height: 16),
                    ],
                    _ResultCard(split: split),
                    const SizedBox(height: 18),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppDropdownField<String>(
                            label: context.s.whatSharing,
                            value: _type,
                            items: [
                              for (final t in sharedExpenseTypes) DropdownMenuItem(value: t.key, child: Text(t.label)),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() {
                                      _type = v ?? _type;
                                      _categoryId = _defaultCategoryId(_type);
                                    }),
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: context.s.description,
                            controller: _descriptionController,
                            hint: context.s.rentDecemberExample,
                            maxLength: 80,
                            enabled: !_isSaving,
                          ),
                          const SizedBox(height: 16),
                          MoneyField(
                            label: context.s.totalAmount,
                            controller: _totalController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 16),
                          _PeopleStepper(
                            value: _people,
                            onChanged: _isSaving ? null : (v) => setState(() => _people = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchRow(
                      title: context.s.saveMyShare,
                      subtitle: context.s.saveMyShareSub,
                      value: _saveMyShare,
                      onChanged: _isSaving ? null : (v) => setState(() => _saveMyShare = v),
                    ),
                    const SizedBox(height: 10),
                    if (_saveMyShare && categories.isNotEmpty)
                      AppDropdownField<String>(
                        key: ValueKey('share-category-$_type'),
                        label: context.s.categoryForMyShare,
                        value: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                        hint: context.s.selectCategory,
                        items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
                        onChanged: _isSaving ? null : (v) => setState(() => _categoryId = v),
                      ),
                    const SizedBox(height: 20),
                    PrimaryButton(label: context.s.saveSplit, onPressed: split == null ? null : _save, isLoading: _isSaving),
                    const SizedBox(height: 28),
                    SectionTitle(context.s.pastSplits),
                    const SizedBox(height: 10),
                    if (_loadingHistory)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_history.isEmpty)
                      Text('${context.s.noSplitsYet}. ${context.s.savedCalculationsHere}', style: mutedText)
                    else
                      for (final item in _history)
                        _HistoryRow(
                          item: item,
                          onAddShare: item.isSavedAsExpense ? null : () => _addShareLater(item),
                          onDelete: () => _delete(item),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// − 3 + control for the number of people.
class _PeopleStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int>? onChanged;
  const _PeopleStepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    CircleButton button(IconData icon, String tooltip, int next, bool enabled) => CircleButton(
          icon: icon,
          tooltip: tooltip,
          onPressed: enabled && onChanged != null ? () => onChanged!(next) : null,
        );

    return Row(
      children: [
        Expanded(
          child: Text(context.s.numberOfPeople,
              style: const TextStyle(
                  fontSize: AppText.body, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.3)),
        ),
        const SizedBox(width: 12),
        button(Icons.remove, context.s.fewerPeople, value - 1, value > minParticipants),
        Container(
          constraints: const BoxConstraints(minWidth: 48),
          alignment: Alignment.center,
          child: Text('$value',
              semanticsLabel: context.s.peopleCount(value),
              style: const TextStyle(
                  fontSize: AppText.title,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  fontFeatures: AppText.tabular)),
        ),
        button(Icons.add, context.s.morePeople, value + 1, value < maxParticipants),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  final SplitResult? split;
  const _ResultCard({required this.split});

  @override
  Widget build(BuildContext context) {
    final s = split;
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Figure(
            label: context.s.eachPersonPays,
            value: s == null ? 'RM —' : Money.format(s.baseShareCents),
            size: AppText.figure,
          ),
          const SizedBox(height: 6),
          Text(
            keepAmounts(s == null
                ? context.s.enterTotalToCalculate
                : s.isEven
                    ? context.s.splitEven(Money.format(s.totalCents), s.participants)
                    : context.s.splitUneven(
                        Money.format(s.totalCents), s.participants, s.extraCentPeople, Money.format(s.higherShareCents))),
            style: mutedText,
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SharedExpense item;
  final VoidCallback? onAddShare;
  final VoidCallback onDelete;
  const _HistoryRow({required this.item, required this.onAddShare, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final type = sharedExpenseTypeFor(item.expenseType);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NavRow(
            icon: item.isSavedAsExpense ? Icons.check : Icons.call_split,
            iconColor: item.isSavedAsExpense ? AppColors.teal : AppColors.gold,
            title: item.description,
            subtitle: '${type.label} · ${Money.format(item.totalCents)} ÷ ${item.participants} = '
                '${Money.format(item.shareCents)} · ${AppDates.formatShort(item.createdAt)}\n'
                '${item.isSavedAsExpense ? context.s.savedAsExpenseTick : context.s.notRecordedAsExpense}',
            trailing: IconButton(
              tooltip: context.s.delete,
              icon: const Icon(Icons.delete_outline, size: 22, color: AppColors.red),
              onPressed: onDelete,
            ),
          ),
          if (onAddShare != null)
            Padding(
              // Lines up with the text beside the icon.
              padding: const EdgeInsets.only(left: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                child: QuietButton(icon: Icons.add, label: context.s.addShare, onPressed: onAddShare),
              ),
            ),
        ],
      ),
    );
  }
}
