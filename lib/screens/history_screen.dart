import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/transaction_record.dart';
import '../providers/dashboard_provider.dart';
import '../repositories/transaction_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import '../widgets/transaction_tile.dart';
import 'quick_add_sheet.dart';
import 'recurring_list_screen.dart';
import 'transaction_form_screen.dart';

enum _TypeFilter { all, income, expense }

/// Transactions tab: every income and expense for a month, with filters,
/// search, and tap-to-edit.
class HistoryScreen extends StatefulWidget {
  /// Another record source, used by tests only.
  final TransactionRepository? transactions;
  const HistoryScreen({super.key, this.transactions});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final _repository = widget.transactions ?? TransactionRepository();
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
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.s.addTransaction,
        onPressed: () => showQuickAddSheet(context),
        icon: const Icon(Icons.add, size: 24),
        label: Text(context.s.add, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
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
              ScreenTitle(context.s.navTransactions),
              const SizedBox(height: 8),
              MonthSelector(month: _month, onChanged: _changeMonth, canGoForward: canGoForward),
              if (_items.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Figure(
                            label: context.s.income, value: Money.format(totals.incomeCents), color: AppColors.teal),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: Figure(label: context.s.expenses, value: Money.format(totals.expenseCents))),
                    ],
                  ),
                ),
              ],
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 14),
                NoteBox(
                  context.s.foundMonthlyExpenses(suggestions.length),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const RecurringListScreen())),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(fontSize: AppText.body, color: AppColors.ink),
                // Rounded search bar.
                decoration: appInputDecoration(hint: context.s.searchTransactionsHint, icon: Icons.search).copyWith(
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                  enabledBorder:
                      OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: AppColors.gold)),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.s.clearSearch,
                          icon: const Icon(Icons.close, size: 18, color: AppColors.gray500),
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in _TypeFilter.values) ...[
                      ChoicePill(
                        label: f == _TypeFilter.all
                            ? context.s.filterAll
                            : (f == _TypeFilter.income ? context.s.income : context.s.expenses),
                        selected: _type == f,
                        onTap: () => setState(() => _type = f),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (categoryNames.isNotEmpty)
                      PopupMenuButton<String>(
                        tooltip: context.s.filterByCategory,
                        // '' means "all categories" (a null value would be treated as cancel)
                        onSelected: (v) => setState(() => _categoryId = v.isEmpty ? null : v),
                        itemBuilder: (_) => [
                          PopupMenuItem<String>(value: '', child: Text(context.s.allCategories)),
                          for (final e in categoryNames.entries)
                            PopupMenuItem<String>(value: e.key, child: Text(e.value)),
                        ],
                        child: ChoicePill(
                          label: _categoryId == null ? context.s.category : (categoryNames[_categoryId] ?? context.s.category),
                          selected: _categoryId != null,
                          opensMenu: true,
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
                EmptyPage(
                  icon: Icons.receipt_long_outlined,
                  title: context.s.noTransactionsIn(AppDates.formatMonth(_month)),
                  message: context.s.tapPlusToRecord,
                )
              else if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Text(context.s.noTransactionsMatch,
                      textAlign: TextAlign.center, style: mutedText),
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
      final label = diff == 0 ? context.s.today : (diff == 1 ? context.s.yesterday : AppDates.format(d));
      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 2),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: mutedText.copyWith(fontWeight: FontWeight.w700)),
            ),
            Text(
              '${dayTotal < 0 ? '−' : '+'}${Money.format(dayTotal.abs())}',
              style: mutedText.copyWith(fontFeatures: AppText.tabular),
            ),
          ],
        ),
      ));
      // A flat list under each date.
      widgets.add(Column(children: dayChildren));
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
