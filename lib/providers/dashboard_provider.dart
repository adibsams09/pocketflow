import 'package:flutter/foundation.dart';

import '../constants/spending_groups.dart';
import '../models/allowance_period.dart';
import '../models/transaction_category.dart';
import '../models/savings_goal.dart';
import '../models/semester_plan.dart';
import '../models/transaction_record.dart';
import '../repositories/allowance_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/savings_repository.dart';
import '../repositories/semester_plan_repository.dart';
import '../repositories/transaction_repository.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';

/// Where the Survival Mode numbers come from.
enum SurvivalSource { allowance, semester }

/// Everything the Home dashboard shows, calculated from real data.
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
  });

  List<SavingsGoal> get activeGoals => goals.where((g) => !g.isCompleted).toList();
  int get totalSavedCents => goals.fold(0, (sum, g) => sum + g.savedCents);
}

/// Loads dashboard data from Supabase and runs the calculations.
/// Every form calls one of the save methods below, which reloads the
/// dashboard so all cards update immediately.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    TransactionRepository? transactions,
    CategoryRepository? categories,
    AllowanceRepository? allowances,
    SemesterPlanRepository? semesters,
    SavingsRepository? savings,
  })  : _transactions = transactions ?? TransactionRepository(),
        _categories = categories ?? CategoryRepository(),
        _allowances = allowances ?? AllowanceRepository(),
        _semesters = semesters ?? SemesterPlanRepository(),
        _savings = savings ?? SavingsRepository();

  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final AllowanceRepository _allowances;
  final SemesterPlanRepository _semesters;
  final SavingsRepository _savings;

  DashboardData? _data;
  List<TransactionCategory> _categoryList = const [];
  bool _isLoading = false;
  String? _error;
  String? _loadedUserId;
  int _generation = 0;

  DashboardData? get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<TransactionCategory> categoriesOfType(String type) =>
      _categoryList.where((c) => c.type == type).toList();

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

      final results = await Future.wait<Object?>([
        _categoryList.isEmpty ? _categories.fetchAll() : Future.value(_categoryList),
        _allowances.fetchCurrent(),
        _semesters.fetchActive(),
        _savings.fetchGoals(),
        _transactions.fetchRecent(limit: 5),
      ]);

      final categories = results[0] as List<TransactionCategory>;
      final allowance = results[1] as AllowancePeriod?;
      final plan = results[2] as SemesterPlan?;
      final goals = results[3] as List<SavingsGoal>;
      final recent = results[4] as List<TransactionRecord>;

      // One query covers last month, the allowance period and the semester.
      var from = AppDates.firstOfPreviousMonth(today);
      if (allowance != null && allowance.receivedDate.isBefore(from)) {
        from = allowance.receivedDate;
      }
      if (plan != null && plan.startDate.isBefore(from)) {
        from = plan.startDate;
      }
      final transactions = await _transactions.fetchBetween(from, today);

      if (generation != _generation) return; // logged out or reloaded meanwhile

      _categoryList = categories;
      _data = _calculate(today, allowance, plan, goals, recent, transactions);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (generation != _generation) return;
      _error = friendlyErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  DashboardData _calculate(
    DateTime today,
    AllowancePeriod? allowance,
    SemesterPlan? plan,
    List<SavingsGoal> goals,
    List<TransactionRecord> recent,
    List<TransactionRecord> transactions,
  ) {
    final allowanceSummary = allowance == null
        ? null
        : calculateAllowance(period: allowance, transactions: transactions, today: today);
    final semesterSummary = plan == null
        ? null
        : calculateSemester(plan: plan, transactions: transactions, today: today);

    // Survival Mode uses the current allowance when there is one, otherwise
    // the semester plan while the semester is running.
    SurvivalAssessment? survival;
    SurvivalSource? source;
    CategoryTotal? suggestion;
    if (allowance != null && allowanceSummary != null && !allowanceSummary.isOverdue) {
      source = SurvivalSource.allowance;
      survival = assessSurvival(
        remainingCents: allowanceSummary.remainingCents,
        dailyLimitCents: allowanceSummary.dailyLimitCents,
        plannedDailyCents: allowanceSummary.plannedDailyCents,
        daysRemaining: allowanceSummary.daysRemaining,
      );
      suggestion = topNonEssentialCategory(
        transactions: transactions,
        from: allowance.receivedDate,
        to: today,
      );
    } else if (plan != null &&
        semesterSummary != null &&
        semesterSummary.status == SemesterStatus.ongoing) {
      source = SurvivalSource.semester;
      survival = assessSurvival(
        remainingCents: semesterSummary.remainingCents,
        dailyLimitCents: semesterSummary.dailyLimitCents,
        plannedDailyCents: semesterSummary.plannedDailyCents,
        daysRemaining: semesterSummary.daysRemaining,
      );
      suggestion = topNonEssentialCategory(
        transactions: transactions,
        from: plan.startDate,
        to: today,
      );
    }

    final monthStart = AppDates.firstOfMonth(today);
    final lastMonthStart = AppDates.firstOfPreviousMonth(today);
    final lastMonthEnd = AppDates.lastOfMonth(lastMonthStart);

    final thisMonthTx =
        transactions.where((t) => AppDates.isWithin(t.date, monthStart, today)).toList();
    final lastMonthTx =
        transactions.where((t) => AppDates.isWithin(t.date, lastMonthStart, lastMonthEnd)).toList();

    return DashboardData(
      allowance: allowance,
      allowanceSummary: allowanceSummary,
      semesterPlan: plan,
      semesterSummary: semesterSummary,
      survival: survival,
      survivalSource: source,
      cutBackSuggestion: suggestion,
      thisMonth: totalsBetween(transactions, monthStart, today),
      spendingGroups: groupSpending(thisMonthTx),
      insight: buildSpendingInsight(thisMonth: thisMonthTx, lastMonth: lastMonthTx),
      goals: goals,
      recent: recent,
    );
  }

  // -------------------------------------------------------------------
  // Actions used by the forms. Each throws on failure so the form can
  // show the error, and reloads the dashboard on success.
  // -------------------------------------------------------------------

  /// Makes sure the category list is available for the forms.
  Future<void> ensureCategories() async {
    if (_categoryList.isNotEmpty) return;
    _categoryList = await _categories.fetchAll();
    notifyListeners();
  }

  Future<void> addTransaction({
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
  }) async {
    await _transactions.insert(TransactionRecord.insertMap(
      type: type,
      categoryId: categoryId,
      amountCents: amountCents,
      title: title,
      note: note,
      date: date,
    ));
    await refresh();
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
    await _savings.addContribution(
      goalId: goal.id,
      amountCents: amountCents,
      date: date,
      note: note,
    );
    if (goal.savedCents + amountCents >= goal.targetCents && !goal.isCompleted) {
      await _savings.setCompleted(goal.id, true);
    }
    await refresh();
  }

  /// Called on logout so the next user never sees old data.
  void clear() {
    _generation++;
    _data = null;
    _categoryList = const [];
    _error = null;
    _isLoading = false;
    _loadedUserId = null;
    notifyListeners();
  }
}
