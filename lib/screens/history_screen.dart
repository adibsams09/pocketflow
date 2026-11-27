import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';
import '../widgets/transaction_tile.dart';
import 'recurring_list_screen.dart';
import 'transaction_form_screen.dart';

enum _TypeFilter { all, income, expense }

/// Transactions tab: every income and expense for a month, with filters,
/// search, and tap-to-edit.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repository = TransactionRepository();
  final _searchController = TextEditingController();

  DateTime _month = AppDates.firstOfMonth(AppDates.today());
  List<TransactionRecord> _items = const [];
  bool _isLoading = true;
  String? _error;
  int _seenVersion = -1;

  _TypeFilter _type = _TypeFilter.all;
  String? _categoryId;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final month = _month;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await _repository.fetchBetween(AppDates.firstOfMonth(month), AppDates.lastOfMonth(month));
      if (!mounted || month != _month) return;
      setState(() => _items = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(DateTime month) {
    setState(() {
      _month = month;
      _categoryId = null;
    });
    _load();
  }

  List<TransactionRecord> get _filtered {
    final q = _query.trim().toLowerCase();
    return _items.where((t) {
      if (_type == _TypeFilter.income && !t.isIncome) return false;
      if (_type == _TypeFilter.expense && !t.isExpense) return false;
      if (_categoryId != null && t.categoryId != _categoryId) return false;
      if (q.isNotEmpty &&
          !t.title.toLowerCase().contains(q) &&
          !t.categoryName.toLowerCase().contains(q) &&
          !(t.note?.toLowerCase().contains(q) ?? false)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _open(TransactionRecord t) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TransactionFormScreen(existing: t)));
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    // Reload whenever data changes anywhere in the app.
    if (dashboard.dataVersion != _seenVersion) {
      _seenVersion = dashboard.dataVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    final today = AppDates.today();
    final canGoForward = _month.isBefore(AppDates.firstOfMonth(today));
    final totals = totalsBetween(_items, AppDates.firstOfMonth(_month), AppDates.lastOfMonth(_month));
    final filtered = _filtered;
    final suggestions = dashboard.visibleSuggestions;

    // Categories that appear this month, for the filter.
    final categoryNames = <String, String>{};
    for (final t in _items) {
      categoryNames[t.categoryId] = t.categoryName;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.green700,
        foregroundColor: AppColors.white,
        tooltip: 'Add transaction',
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransactionFormScreen())),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.green700,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              const Text('Transactions',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 12),
              MonthSelector(month: _month, onChanged: _changeMonth, canGoForward: canGoForward),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _TotalBox(label: 'Income', cents: totals.incomeCents, color: AppColors.green700)),
                  const SizedBox(width: 10),
                  Expanded(child: _TotalBox(label: 'Expenses', cents: totals.expenseCents, color: AppColors.ink)),
                ],
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Material(
                  color: AppColors.limeBg,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const RecurringListScreen())),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_outlined, size: 18, color: AppColors.green800),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              suggestions.length == 1
                                  ? 'We found 1 expense that looks monthly. Make it recurring?'
                                  : 'We found ${suggestions.length} expenses that look monthly. Make them recurring?',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.green900, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18, color: AppColors.green800),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: appInputDecoration(hint: 'Search description, category or note', icon: Icons.search).copyWith(
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close, size: 18, color: AppColors.gray500),
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in _TypeFilter.values) ...[
                      _FilterChip(
                        label: f == _TypeFilter.all ? 'All' : (f == _TypeFilter.income ? 'Income' : 'Expenses'),
                        selected: _type == f,
                        onTap: () => setState(() => _type = f),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (categoryNames.isNotEmpty)
                      PopupMenuButton<String>(
                        tooltip: 'Filter by category',
                        // '' means "all categories" (a null value would be treated as cancel)
                        onSelected: (v) => setState(() => _categoryId = v.isEmpty ? null : v),
                        itemBuilder: (_) => [
                          const PopupMenuItem<String>(value: '', child: Text('All categories')),
                          for (final e in categoryNames.entries)
                            PopupMenuItem<String>(value: e.key, child: Text(e.value)),
                        ],
                        child: _FilterChip(
                          label: _categoryId == null ? 'Category ▾' : '${categoryNames[_categoryId] ?? 'Category'} ▾',
                          selected: _categoryId != null,
                          onTap: null,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              if (_isLoading && _items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: AppColors.green700)),
                )
              else if (_items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.gray200),
                  ),
                  child: EmptyStateContent(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions in ${AppDates.formatMonth(_month)}',
                    message: 'Tap + to record your income or spending.',
                  ),
                )
              else if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Text('No transactions match your filters.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.gray600)),
                )
              else
                ..._buildGroups(filtered),
            ],
          ),
        ),
      ),
    );
  }

  /// Groups transactions under a date header ("Today", "26 Nov 2026").
  List<Widget> _buildGroups(List<TransactionRecord> items) {
    final widgets = <Widget>[];
    final today = AppDates.today();
    DateTime? currentDay;
    var dayTotal = 0;
    var dayChildren = <Widget>[];

    void flush() {
      if (currentDay == null) return;
      final d = currentDay;
      final diff = AppDates.daysBetween(d, today);
      final label = diff == 0 ? 'Today' : (diff == 1 ? 'Yesterday' : AppDates.format(d));
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.gray600)),
            ),
            Text(
              '${dayTotal < 0 ? '−' : '+'}${Money.format(dayTotal.abs())}',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.gray500),
            ),
          ],
        ),
      ));
      widgets.add(Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gray200),
        ),
        child: Column(children: dayChildren),
      ));
    }

    for (final t in items) {
      if (currentDay == null || t.date != currentDay) {
        flush();
        currentDay = t.date;
        dayTotal = 0;
        dayChildren = <Widget>[];
      }
      dayTotal += t.isIncome ? t.amountCents : -t.amountCents;
      dayChildren.add(TransactionTile(transaction: t, onTap: () => _open(t)));
    }
    flush();
    return widgets;
  }
}

class _TotalBox extends StatelessWidget {
  final String label;
  final int cents;
  final Color color;
  const _TotalBox({required this.label, required this.cents, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gray200),
      ),
      child: StatItem(label: label, value: Money.format(cents), valueColor: color),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.green700 : AppColors.white,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: selected ? AppColors.green700 : AppColors.gray300),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.white : AppColors.gray700,
        ),
      ),
    );
    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }
}
