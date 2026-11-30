import 'package:flutter/foundation.dart';

import '../constants/spending_groups.dart';
import '../models/allowance_period.dart';
import '../models/app_notification.dart';
import '../models/monthly_budget.dart';
import '../models/notification_settings.dart';
import '../models/recurring_transaction.dart';
import '../models/savings_goal.dart';
import '../models/semester_plan.dart';
import '../models/shared_expense.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import '../repositories/allowance_repository.dart';
import '../repositories/budget_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/recurring_repository.dart';
import '../repositories/savings_repository.dart';
import '../repositories/semester_plan_repository.dart';
import '../repositories/shared_expense_repository.dart';
import '../repositories/transaction_repository.dart';
import '../utils/alert_rules.dart';
import '../utils/budget_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/pattern_detector.dart';
import '../services/local_notification_service.dart';
import '../utils/recurring_scheduler.dart';
import '../utils/reminder_planner.dart';

/// Where the Survival Mode numbers come from.
enum SurvivalSource { allowance, semester }

/// Everything the Home dashboard (and the bell) shows, from real data.
class DashboardData {
  final AllowancePeriod? allowance;
  final AllowanceSummary? allowanceSummary;
  final SemesterPlan? semesterPlan;
  final SemesterSummary? semesterSummary;
  final SurvivalAssessment? survival;
  final SurvivalSource? survivalSource;
  final CategoryTotal? cutBackSuggestion;
  final PeriodTotals thisMonth;
  final List<GroupTotal> spendingGroups;
  final String? insight;
  final List<SavingsGoal> goals;
  final List<TransactionRecord> recent;

  // Phase 3
  final List<BudgetStatus> budgetStatuses; // this month
  final List<AppNotification> notifications;
  final List<RecurringTransaction> recurring;
  final List<RecurringSuggestion> recurringSuggestions;

  // Phase 4: transactions loaded for the dashboard (from the start of the
  // month before last, the allowance period or the semester, whichever is
  // earliest). Used by the Survival Mode and Insights detail screens.
  final List<TransactionRecord> periodTransactions;

  const DashboardData({
    required this.allowance,
    required this.allowanceSummary,
    required this.semesterPlan,
    required this.semesterSummary,
    required this.survival,
    required this.survivalSource,
    required this.cutBackSuggestion,
    required this.thisMonth,
    required this.spendingGroups,
    required this.insight,
    required this.goals,
    required this.recent,
    required this.budgetStatuses,
    required this.notifications,
    required this.recurring,
    required this.recurringSuggestions,
    required this.periodTransactions,
  });

  List<SavingsGoal> get activeGoals => goals.where((g) => !g.isCompleted).toList();
  int get totalSavedCents => goals.fold(0, (sum, g) => sum + g.savedCents);
  int get unreadCount => notifications.where((n) => !n.isRead).length;
}

/// Loads dashboard data from Supabase and runs the calculations.
///
/// Every change made by a form goes through one of the methods below,
/// which then reloads everything. [dataVersion] increases after each
/// successful load so other tabs (Transactions, Budget) know to reload.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    TransactionRepository? transactions,
    CategoryRepository? categories,
    AllowanceRepository? allowances,
    SemesterPlanRepository? semesters,
    SavingsRepository? savings,
    BudgetRepository? budgets,
    NotificationRepository? notifications,
    RecurringRepository? recurring,
    SharedExpenseRepository? sharedExpenses,
    ProfileRepository? profiles,
    LocalNotificationService? localNotifications,
  })  : _transactions = transactions ?? TransactionRepository(),
        _categories = categories ?? CategoryRepository(),
        _allowances = allowances ?? AllowanceRepository(),
        _semesters = semesters ?? SemesterPlanRepository(),
        _savings = savings ?? SavingsRepository(),
        _budgets = budgets ?? BudgetRepository(),
        _notifications = notifications ?? NotificationRepository(),
        _recurring = recurring ?? RecurringRepository(),
        _sharedExpenses = sharedExpenses ?? SharedExpenseRepository(),
        _profiles = profiles ?? ProfileRepository(),
        _local = localNotifications ?? LocalNotificationService.instance;

  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final AllowanceRepository _allowances;
  final SemesterPlanRepository _semesters;
  final SavingsRepository _savings;
  final BudgetRepository _budgets;
  final NotificationRepository _notifications;
  final RecurringRepository _recurring;
  final SharedExpenseRepository _sharedExpenses;
  final ProfileRepository _profiles;
  final LocalNotificationService _local;

  NotificationSettings _settings = const NotificationSettings();
  NotificationSettings get notificationSettings => _settings;

  DashboardData? _data;
  List<TransactionCategory> _categoryList = const [];
  final Set<String> _dismissedSuggestions = {};
  bool _isLoading = false;
  String? _error;
  String? _loadedUserId;
  int _generation = 0;
  int _dataVersion = 0;

  DashboardData? get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get dataVersion => _dataVersion;

  List<TransactionCategory> get categories => _categoryList;

  List<TransactionCategory> categoriesOfType(String type) =>
      _categoryList.where((c) => c.type == type).toList();

  /// Suggestions not dismissed during this session.
  List<RecurringSuggestion> get visibleSuggestions => (_data?.recurringSuggestions ?? const [])
      .where((s) => !_dismissedSuggestions.contains(s.key))
      .toList();

  /// Loads once per signed-in user.
  Future<void> loadFor(String userId) async {
    if (_loadedUserId == userId && (_data != null || _isLoading)) return;
    _loadedUserId = userId;
    await refresh();
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final today = AppDates.today();

      // 1. Record any recurring items that are due (safe to repeat).
      await _recordDueRecurring(today);

      // 2. Load everything in parallel.
      final results = await Future.wait<Object?>([
        _categoryList.isEmpty ? _categories.fetchAll() : Future.value(_categoryList),
        _allowances.fetchCurrent(),
        _semesters.fetchActive(),
        _savings.fetchGoals(),
        _transactions.fetchRecent(limit: 5),
        _budgets.fetchForMonth(today),
        _recurring.fetchAll(),
        _profiles.fetchNotificationSettings(),
      ]);

      final categories = results[0] as List<TransactionCategory>;
      final allowance = results[1] as AllowancePeriod?;
      final plan = results[2] as SemesterPlan?;
      final goals = results[3] as List<SavingsGoal>;
      final recent = results[4] as List<TransactionRecord>;
      final budgets = results[5] as List<MonthlyBudget>;
      final recurring = results[6] as List<RecurringTransaction>;
      final settings = results[7] as NotificationSettings;

      // One query covers the last two months (patterns), the allowance
      // period and the semester.
      var from = AppDates.firstOfPreviousMonth(AppDates.firstOfPreviousMonth(today));
      if (allowance != null && allowance.receivedDate.isBefore(from)) from = allowance.receivedDate;
      if (plan != null && plan.startDate.isBefore(from)) from = plan.startDate;
      final transactions = await _transactions.fetchBetween(from, today);

      final calc = _calculate(today, allowance, plan, goals, transactions, budgets);

      // 3. Create alerts (duplicates are ignored by the database), then
      //    load the bell list.
      final newAlerts = await _notifications.insertDrafts(calc.alerts);
      final notifications = await _notifications.fetchRecent();

      if (generation != _generation) return; // logged out or reloaded meanwhile

      // 4. Phone notifications: show new alerts, refresh scheduled reminders.
      _settings = settings;
      await _syncPhoneNotifications(
        newAlerts: newAlerts,
        recurring: recurring,
        goals: goals,
        plan: plan,
      );
      if (generation != _generation) return;

      _categoryList = categories;
      _data = DashboardData(
        allowance: allowance,
        allowanceSummary: calc.allowanceSummary,
        semesterPlan: plan,
        semesterSummary: calc.semesterSummary,
        survival: calc.survival,
        survivalSource: calc.source,
        cutBackSuggestion: calc.suggestion,
        thisMonth: calc.thisMonth,
        spendingGroups: calc.groups,
        insight: calc.insight,
        goals: goals,
        recent: recent,
        budgetStatuses: calc.budgetStatuses,
        notifications: notifications,
        recurring: recurring,
        recurringSuggestions: detectMonthlyPatterns(
          transactions: transactions,
          recurring: recurring,
          today: today,
        ),
        periodTransactions: transactions,
      );
      _isLoading = false;
      _dataVersion++;
      notifyListeners();
    } catch (e) {
      if (generation != _generation) return;
      _error = friendlyErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Shows new alerts as Android notifications and re-plans reminders.
  /// Failures here never break the dashboard.
  Future<void> _syncPhoneNotifications({
    required List<AppNotification> newAlerts,
    required List<RecurringTransaction> recurring,
    required List<SavingsGoal> goals,
    required SemesterPlan? plan,
  }) async {
    try {
      if (!_settings.enabled) {
        await _local.cancelAll();
        return;
      }
      await _local.showAlerts(newAlerts);
      await _local.syncReminders(planReminders(
        now: DateTime.now(),
        settings: _settings,
        recurring: recurring,
        goals: goals,
        semesterPlan: plan,
      ));
    } catch (e) {
      debugPrint('Phone notification sync failed: $e');
    }
  }

  /// Records occurrences of recurring items that are due today or earlier.
  Future<void> _recordDueRecurring(DateTime today) async {
    final due = await _recurring.fetchDue(today);
    for (final item in due) {
      final result = dueOccurrences(item, today);
      if (result.dates.isEmpty) continue;
      await _transactions.insertRecurringOccurrences([
        for (final date in result.dates)
          TransactionRecord.insertMap(
            type: item.type,
            categoryId: item.categoryId,
            amountCents: item.amountCents,
            title: item.title,
            note: item.note,
            date: date,
            recurringId: item.id,
          ),
      ]);
      await _recurring.setNextDueDate(item.id!, result.nextDueDate);
    }
  }

  _Calculated _calculate(
    DateTime today,
    AllowancePeriod? allowance,
    SemesterPlan? plan,
    List<SavingsGoal> goals,
    List<TransactionRecord> transactions,
    List<MonthlyBudget> budgets,
  ) {
    final allowanceSummary = allowance == null
        ? null
        : calculateAllowance(period: allowance, transactions: transactions, today: today);
    final semesterSummary =
        plan == null ? null : calculateSemester(plan: plan, transactions: transactions, today: today);

    // Survival Mode uses the current allowance when there is one, otherwise
    // the semester plan while the semester is running.
    SurvivalAssessment? survival;
    SurvivalSource? source;
    CategoryTotal? suggestion;
    String? periodId;
    if (allowance != null && allowanceSummary != null && !allowanceSummary.isOverdue) {
      source = SurvivalSource.allowance;
      periodId = 'allowance-${allowance.id}';
      survival = assessSurvival(
        remainingCents: allowanceSummary.remainingCents,
        dailyLimitCents: allowanceSummary.dailyLimitCents,
        plannedDailyCents: allowanceSummary.plannedDailyCents,
        daysRemaining: allowanceSummary.daysRemaining,
      );
      suggestion = topNonEssentialCategory(transactions: transactions, from: allowance.receivedDate, to: today);
    } else if (plan != null && semesterSummary != null && semesterSummary.status == SemesterStatus.ongoing) {
      source = SurvivalSource.semester;
      periodId = 'semester-${plan.id}';
      survival = assessSurvival(
        remainingCents: semesterSummary.remainingCents,
        dailyLimitCents: semesterSummary.dailyLimitCents,
        plannedDailyCents: semesterSummary.plannedDailyCents,
        daysRemaining: semesterSummary.daysRemaining,
      );
      suggestion = topNonEssentialCategory(transactions: transactions, from: plan.startDate, to: today);
    }

    final monthStart = AppDates.firstOfMonth(today);
    final lastMonthStart = AppDates.firstOfPreviousMonth(today);
    final lastMonthEnd = AppDates.lastOfMonth(lastMonthStart);
    final thisMonthTx = transactions.where((t) => AppDates.isWithin(t.date, monthStart, today)).toList();
    final lastMonthTx =
        transactions.where((t) => AppDates.isWithin(t.date, lastMonthStart, lastMonthEnd)).toList();

    final budgetStatuses = calculateBudgetStatuses(budgets: budgets, transactions: thisMonthTx, month: today);

    final alerts = buildAlerts(
      today: today,
      budgets: budgetStatuses,
      survival: survival,
      survivalSourceLabel: source == SurvivalSource.allowance ? 'allowance' : 'semester budget',
      survivalPeriodId: periodId,
      goals: goals,
      semesterPlan: plan,
      semesterSummary: semesterSummary,
    );

    return _Calculated(
      allowanceSummary: allowanceSummary,
      semesterSummary: semesterSummary,
      survival: survival,
      source: source,
      suggestion: suggestion,
      thisMonth: totalsBetween(transactions, monthStart, today),
      groups: groupSpending(thisMonthTx),
      insight: buildSpendingInsight(thisMonth: thisMonthTx, lastMonth: lastMonthTx),
      budgetStatuses: budgetStatuses,
      alerts: alerts,
    );
  }

  // -------------------------------------------------------------------
  // Actions used by the screens. Each throws on failure so the screen can
  // show the error, and reloads the dashboard on success.
  // -------------------------------------------------------------------

  /// Makes sure the category list is available for the forms.
  Future<void> ensureCategories({bool force = false}) async {
    if (_categoryList.isNotEmpty && !force) return;
    _categoryList = await _categories.fetchAll();
    notifyListeners();
  }

  /// Adds a transaction. With [repeat], a recurring item starting on
  /// [date] is created instead, and its first occurrence is recorded by
  /// the scheduler (so it is never recorded twice).
  Future<void> addTransaction({
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
    RecurringFrequency? repeat,
  }) async {
    if (repeat != null) {
      await _recurring.insert(RecurringTransaction(
        type: type,
        categoryId: categoryId,
        amountCents: amountCents,
        title: title,
        note: note,
        frequency: repeat,
        startDate: date,
        nextDueDate: date,
      ));
    } else {
      await _transactions.insert(TransactionRecord.insertMap(
        type: type,
        categoryId: categoryId,
        amountCents: amountCents,
        title: title,
        note: note,
        date: date,
      ));
    }
    await refresh();
  }

  Future<void> updateTransaction({
    required String id,
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
  }) async {
    await _transactions.update(
      id,
      TransactionRecord.updateMap(
        type: type,
        categoryId: categoryId,
        amountCents: amountCents,
        title: title,
        note: note,
        date: date,
      ),
    );
    await refresh();
  }

  Future<void> deleteTransaction(String id) async {
    await _transactions.delete(id);
    await refresh();
  }

  /// Creates a category owned by the student and returns it.
  Future<TransactionCategory> createCustomCategory({
    required String name,
    required String type,
    required String icon,
    required bool isEssential,
  }) async {
    final category = await _categories.createCustom(
      name: name,
      type: type,
      icon: icon,
      isEssential: isEssential,
    );
    _categoryList = [..._categoryList, category];
    notifyListeners();
    return category;
  }

  /// Saves an allowance. For a new allowance, [recordAsIncome] also creates
  /// a linked income transaction so it appears in income history and
  /// reports, without being counted twice.
  Future<void> saveAllowance(AllowancePeriod period, {bool recordAsIncome = false}) async {
    if (period.id == null) {
      String? incomeId;
      if (recordAsIncome) {
        incomeId = await _createIncomeForAllowance(period);
      }
      try {
        await _allowances.insert(period.copyWith(incomeTransactionId: incomeId));
      } catch (_) {
        // Undo the income record so no orphan transaction is left behind.
        if (incomeId != null) {
          try {
            await _transactions.delete(incomeId);
          } catch (_) {
            // Ignore: the original error below is more useful to the user.
          }
        }
        rethrow;
      }
    } else {
      await _allowances.update(period);
      // Keep the linked income record in step with the allowance.
      final linkedId = period.incomeTransactionId;
      if (linkedId != null) {
        await _transactions.update(linkedId, {
          'amount': Money.toDb(period.amountCents),
          'transaction_date': AppDates.toDb(period.receivedDate),
        });
      }
    }
    await refresh();
  }

  Future<String> _createIncomeForAllowance(AllowancePeriod period) async {
    await ensureCategories();
    final key = incomeCategoryKeyForSource(period.source);
    final incomeCategories = categoriesOfType('income');
    if (incomeCategories.isEmpty) {
      throw StateError('Income categories are missing. Please run the database migration.');
    }
    final category = incomeCategories.firstWhere(
      (c) => c.key == key,
      orElse: () => incomeCategories.last,
    );
    return _transactions.insert(TransactionRecord.insertMap(
      type: 'income',
      categoryId: category.id,
      amountCents: period.amountCents,
      title: category.name,
      note: 'Recorded from Allowance Tracker',
      date: period.receivedDate,
    ));
  }

  Future<void> saveSemesterPlan(SemesterPlan plan) async {
    if (plan.id == null) {
      await _semesters.createActive(plan);
    } else {
      await _semesters.update(plan);
    }
    await refresh();
  }

  Future<void> createSavingsGoal({
    required String name,
    String? templateKey,
    required int targetCents,
    DateTime? targetDate,
  }) async {
    await _savings.createGoal(
      name: name,
      templateKey: templateKey,
      targetCents: targetCents,
      targetDate: targetDate,
    );
    await refresh();
  }

  /// Adds money to a goal and marks it completed once the target is reached.
  Future<void> addSavingsContribution({
    required SavingsGoal goal,
    required int amountCents,
    required DateTime date,
    String? note,
  }) async {
    await _savings.addContribution(goalId: goal.id, amountCents: amountCents, date: date, note: note);
    if (goal.savedCents + amountCents >= goal.targetCents && !goal.isCompleted) {
      await _savings.setCompleted(goal.id, true);
    }
    await refresh();
  }

  // ---- Monthly budgets ----

  Future<void> saveBudget({
    String? id,
    required DateTime month,
    String? categoryId,
    required int limitCents,
  }) async {
    if (id == null) {
      await _budgets.insert(month: month, categoryId: categoryId, limitCents: limitCents);
    } else {
      await _budgets.updateLimit(id, limitCents);
    }
    await refresh();
  }

  Future<void> deleteBudget(String id) async {
    await _budgets.delete(id);
    await refresh();
  }

  /// Copies last month's budgets into [month], skipping budgets that
  /// already exist. Returns how many were copied.
  Future<int> copyBudgetsFromPreviousMonth(DateTime month) async {
    final previous = await _budgets.fetchForMonth(AppDates.firstOfPreviousMonth(month));
    final current = await _budgets.fetchForMonth(month);
    final existing = current.map((b) => b.categoryId ?? 'overall').toSet();
    var copied = 0;
    for (final b in previous) {
      if (existing.contains(b.categoryId ?? 'overall')) continue;
      await _budgets.insert(month: month, categoryId: b.categoryId, limitCents: b.limitCents);
      copied++;
    }
    await refresh();
    return copied;
  }

  // ---- Recurring ----

  Future<void> saveRecurring(RecurringTransaction item) async {
    if (item.id == null) {
      await _recurring.insert(item);
    } else {
      await _recurring.update(item);
    }
    await refresh();
  }

  Future<void> setRecurringActive(RecurringTransaction item, bool active) async {
    await _recurring.setActive(item.id!, active);
    // When resuming, skip dates that passed while paused.
    if (active && item.nextDueDate.isBefore(AppDates.today())) {
      var next = item.nextDueDate;
      final today = AppDates.today();
      while (next.isBefore(today)) {
        next = nextOccurrence(current: next, start: item.startDate, frequency: item.frequency);
      }
      await _recurring.setNextDueDate(item.id!, next);
    }
    await refresh();
  }

  /// Deletes the recurring item. Records already created are kept.
  Future<void> deleteRecurring(String id) async {
    await _recurring.delete(id);
    await refresh();
  }

  /// Turns a detected pattern into a monthly recurring expense starting
  /// next month on the same day (this month may already be paid).
  Future<void> acceptSuggestion(RecurringSuggestion s) async {
    final today = AppDates.today();
    final lastDay = DateTime(today.year, today.month + 2, 0).day;
    final start = DateTime(today.year, today.month + 1, s.dayOfMonth > lastDay ? lastDay : s.dayOfMonth);
    _dismissedSuggestions.add(s.key);
    await saveRecurring(RecurringTransaction(
      type: 'expense',
      categoryId: s.categoryId,
      amountCents: s.amountCents,
      title: s.title,
      frequency: RecurringFrequency.monthly,
      startDate: start,
      nextDueDate: start,
    ));
  }

  void dismissSuggestion(RecurringSuggestion s) {
    _dismissedSuggestions.add(s.key);
    notifyListeners();
  }

  // ---- Notifications ----

  Future<void> markNotificationRead(String id) async {
    await _notifications.markRead(id);
    await _reloadNotifications();
  }

  Future<void> markAllNotificationsRead() async {
    await _notifications.markAllRead();
    await _reloadNotifications();
  }

  Future<void> _reloadNotifications() async {
    final current = _data;
    if (current == null) return;
    final list = await _notifications.fetchRecent();
    _data = DashboardData(
      allowance: current.allowance,
      allowanceSummary: current.allowanceSummary,
      semesterPlan: current.semesterPlan,
      semesterSummary: current.semesterSummary,
      survival: current.survival,
      survivalSource: current.survivalSource,
      cutBackSuggestion: current.cutBackSuggestion,
      thisMonth: current.thisMonth,
      spendingGroups: current.spendingGroups,
      insight: current.insight,
      goals: current.goals,
      recent: current.recent,
      budgetStatuses: current.budgetStatuses,
      notifications: list,
      recurring: current.recurring,
      recurringSuggestions: current.recurringSuggestions,
      periodTransactions: current.periodTransactions,
    );
    notifyListeners();
  }

  // ---- Notification settings (Phase 4) ----

  Future<void> saveNotificationSettings(NotificationSettings settings) async {
    await _profiles.updateNotificationSettings(settings);
    _settings = settings;
    notifyListeners();
    final d = _data;
    await _syncPhoneNotifications(
      newAlerts: const [],
      recurring: d?.recurring ?? const [],
      goals: d?.goals ?? const [],
      plan: d?.semesterPlan,
    );
  }

  // ---- Shared Expense Calculator (Phase 4) ----

  Future<List<SharedExpense>> fetchSharedExpenses() => _sharedExpenses.fetchAll();

  /// Saves a calculation. With [myShareCategoryId], the student's share is
  /// also recorded as an expense, linked so it can never be saved twice.
  Future<void> saveSharedExpense({
    required String description,
    required String expenseType,
    required int totalCents,
    required int participants,
    required int shareCents,
    String? myShareCategoryId,
    DateTime? date,
  }) async {
    final id = await _sharedExpenses.insert(
      description: description,
      expenseType: expenseType,
      totalCents: totalCents,
      participants: participants,
      shareCents: shareCents,
    );
    if (myShareCategoryId != null) {
      await _insertMyShare(
        sharedExpenseId: id,
        description: description,
        categoryId: myShareCategoryId,
        shareCents: shareCents,
        date: date ?? AppDates.today(),
      );
    }
    await refresh();
  }

  /// Records "my share" for a calculation saved earlier.
  Future<void> addMyShare(SharedExpense item, {required String categoryId, DateTime? date}) async {
    await _insertMyShare(
      sharedExpenseId: item.id,
      description: item.description,
      categoryId: categoryId,
      shareCents: item.shareCents,
      date: date ?? AppDates.today(),
    );
    await refresh();
  }

  Future<void> _insertMyShare({
    required String sharedExpenseId,
    required String description,
    required String categoryId,
    required int shareCents,
    required DateTime date,
  }) async {
    await _transactions.insert(TransactionRecord.insertMap(
      type: 'expense',
      categoryId: categoryId,
      amountCents: shareCents,
      title: '$description (my share)',
      note: 'From Shared Expense Calculator',
      date: date,
      sharedExpenseId: sharedExpenseId,
    ));
  }

  /// Deletes a saved calculation. An expense already recorded from it is kept.
  Future<void> deleteSharedExpense(String id) async {
    await _sharedExpenses.delete(id);
    await refresh();
  }

  /// Called on logout so the next user never sees old data.
  void clear() {
    _generation++;
    _settings = const NotificationSettings();
    // No reminders for a signed-out user.
    _local.cancelAll().catchError((Object e) => debugPrint('Cancel reminders failed: $e'));
    _data = null;
    _categoryList = const [];
    _dismissedSuggestions.clear();
    _error = null;
    _isLoading = false;
    _loadedUserId = null;
    notifyListeners();
  }
}

/// Internal bundle of calculated values.
class _Calculated {
  final AllowanceSummary? allowanceSummary;
  final SemesterSummary? semesterSummary;
  final SurvivalAssessment? survival;
  final SurvivalSource? source;
  final CategoryTotal? suggestion;
  final PeriodTotals thisMonth;
  final List<GroupTotal> groups;
  final String? insight;
  final List<BudgetStatus> budgetStatuses;
  final List<NotificationDraft> alerts;

  const _Calculated({
    required this.allowanceSummary,
    required this.semesterSummary,
    required this.survival,
    required this.source,
    required this.suggestion,
    required this.thisMonth,
    required this.groups,
    required this.insight,
    required this.budgetStatuses,
    required this.alerts,
  });
}
