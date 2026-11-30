import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/shared_expense.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/shared_split.dart';
import '../widgets/dashboard/dashboard_card.dart';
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
      setState(() => _errorMessage = 'Each person must pay at least RM 0.01.');
      return;
    }
    if (_saveMyShare && _categoryId == null) {
      setState(() => _errorMessage = 'Please choose a category for your share.');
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
            ? 'Saved. Your share of ${Money.format(split.baseShareCents)} was added as an expense.'
            : 'Calculation saved.',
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
      showAppSnackBar(context, '${Money.format(item.shareCents)} added as an expense.');
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  Future<void> _delete(SharedExpense item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this split?',
      message: item.isSavedAsExpense
          ? 'The calculation is removed. The expense already recorded for your share is kept.'
          : 'The calculation will be removed.',
      confirmLabel: 'Delete',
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
            const ScreenHeader('Shared Expense Calculator'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const InfoBox('Split rent, bills or a group meal equally, then record only your share.'),
                    const SizedBox(height: 16),
                    if (_errorMessage != null) ...[
                      ErrorBanner(_errorMessage!),
                      const SizedBox(height: 14),
                    ],
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppDropdownField<String>(
                            label: 'What are you sharing?',
                            value: _type,
                            icon: Icons.groups_outlined,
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
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Description',
                            controller: _descriptionController,
                            hint: 'e.g. Rent December (optional)',
                            icon: Icons.short_text,
                            maxLength: 80,
                            enabled: !_isSaving,
                          ),
                          const SizedBox(height: 14),
                          MoneyField(
                            label: 'Total amount',
                            controller: _totalController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 14),
                          const FieldLabel('Number of people (including you)'),
                          _PeopleStepper(
                            value: _people,
                            onChanged: _isSaving ? null : (v) => setState(() => _people = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ResultCard(split: split),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      value: _saveMyShare,
                      onChanged: _isSaving ? null : (v) => setState(() => _saveMyShare = v),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Save my share as an expense',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      subtitle: const Text('Recorded once, linked to this split.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                    ),
                    if (_saveMyShare && categories.isNotEmpty)
                      AppDropdownField<String>(
                        key: ValueKey('share-category-$_type'),
                        label: 'Category for my share',
                        value: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                        hint: 'Select category',
                        icon: Icons.category_outlined,
                        items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
                        onChanged: _isSaving ? null : (v) => setState(() => _categoryId = v),
                      ),
                    const SizedBox(height: 20),
                    PrimaryButton(label: 'Save split', onPressed: split == null ? null : _save, isLoading: _isSaving),
                    const SizedBox(height: 24),
                    DashboardCard(
                      title: 'Past splits',
                      icon: Icons.history,
                      child: _loadingHistory
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                            )
                          : _history.isEmpty
                              ? const EmptyStateContent(
                                  icon: Icons.call_split,
                                  title: 'No splits yet',
                                  message: 'Your saved calculations will appear here.',
                                )
                              : Column(
                                  children: [
                                    for (final item in _history)
                                      _HistoryRow(
                                        item: item,
                                        onAddShare: item.isSavedAsExpense ? null : () => _addShareLater(item),
                                        onDelete: () => _delete(item),
                                      ),
                                  ],
                                ),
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
    Widget button(IconData icon, int next, bool enabled) => Material(
          color: enabled ? AppColors.green100 : AppColors.gray100,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled && onChanged != null ? () => onChanged!(next) : null,
            child: SizedBox(
              width: 46,
              height: 46,
              child: Icon(icon, color: enabled ? AppColors.green800 : AppColors.gray300),
            ),
          ),
        );

    return Row(
      children: [
        button(Icons.remove, value - 1, value > minParticipants),
        Expanded(
          child: Text(
            '$value ${value == 1 ? 'person' : 'people'}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
        ),
        button(Icons.add, value + 1, value < maxParticipants),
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.primaryGradient),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EACH PERSON PAYS',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6)),
          const SizedBox(height: 6),
          Text(
            s == null ? 'RM —' : Money.format(s.baseShareCents),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.white),
          ),
          const SizedBox(height: 6),
          Text(
            s == null
                ? 'Enter the total amount to calculate.'
                : s.isEven
                    ? '${Money.format(s.totalCents)} ÷ ${s.participants} people'
                    : '${Money.format(s.totalCents)} ÷ ${s.participants} people. '
                        '${s.extraCentPeople} ${s.extraCentPeople == 1 ? 'person pays' : 'people pay'} '
                        '${Money.format(s.higherShareCents)} so the total adds up exactly.',
            style: const TextStyle(fontSize: 12, color: AppColors.green100, height: 1.4),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(
                  '${type.label} · ${Money.format(item.totalCents)} ÷ ${item.participants} = '
                  '${Money.format(item.shareCents)} · ${AppDates.formatShort(item.createdAt)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.gray600),
                ),
                const SizedBox(height: 2),
                Text(
                  item.isSavedAsExpense ? '✓ Saved as expense' : 'Not recorded as expense',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: item.isSavedAsExpense ? AppColors.green700 : AppColors.gray500,
                  ),
                ),
              ],
            ),
          ),
          if (onAddShare != null)
            TextButton(
              onPressed: onAddShare,
              child: const Text('Add share', style: TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
            ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.gray500),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
