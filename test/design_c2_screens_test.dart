import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/constants/spending_groups.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/monthly_budget.dart';
import 'package:mybudget_flutter/models/savings_contribution.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/providers/dashboard_provider.dart';
import 'package:mybudget_flutter/repositories/transaction_repository.dart';
import 'package:mybudget_flutter/screens/history_screen.dart';
import 'package:mybudget_flutter/screens/insights_detail_screen.dart';
import 'package:mybudget_flutter/screens/reports_screen.dart';
import 'package:mybudget_flutter/screens/savings_goal_detail_screen.dart';
import 'package:mybudget_flutter/screens/savings_goals_screen.dart';
import 'package:mybudget_flutter/screens/semester_detail_screen.dart';
import 'package:mybudget_flutter/screens/survival_detail_screen.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/budget_calculator.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/utils/pattern_detector.dart';
import 'package:mybudget_flutter/widgets/dashboard/dashboard_card.dart';
import 'package:mybudget_flutter/widgets/design_a.dart';
import 'package:mybudget_flutter/widgets/form_fields.dart';
import 'package:provider/provider.dart';

import 'design_c1_test.dart' show loadAppFonts;

// Phase C2 (25/12/2026): Transactions, Reports, Insights, Savings, Semester
// and Survival. Sample data only; no Supabase. Overflow fails the tests.

final _today = AppDates.today();
DateTime _day(int offset) => DateTime(_today.year, _today.month, _today.day + offset);

class FakeTransactions implements TransactionRepository {
  FakeTransactions(this.list);
  final List<TransactionRecord> list;
  @override
  Future<List<TransactionRecord>> fetchBetween(DateTime from, DateTime to) async =>
      [for (final t in list) if (AppDates.isWithin(t.date, from, to)) t];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDashboard extends ChangeNotifier implements DashboardProvider {
  FakeDashboard(this.data);
  @override
  final DashboardData data;
  @override
  int get dataVersion => 1;
  @override
  List<RecurringSuggestion> get visibleSuggestions => data.recurringSuggestions;
  bool? completedTo;
  int removed = 0;
  @override
  Future<List<SavingsContribution>> fetchContributions(String goalId) async => [
        SavingsContribution(id: 'c1', goalId: goalId, amountCents: 20000, date: _day(-5), note: 'Lebihan elaun bulan ini'),
        SavingsContribution(id: 'c2', goalId: goalId, amountCents: 80000, date: _day(-30), note: null),
      ];
  @override
  Future<void> setSavingsGoalCompleted(SavingsGoal goal, bool completed) async => completedTo = completed;
  @override
  Future<void> deleteContribution(SavingsGoal goal, SavingsContribution c) async => removed++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionRecord record(String id, String title, String category, String icon, int cents, int day,
        {String type = 'expense', bool essential = true}) =>
    TransactionRecord(
      id: id,
      type: type,
      categoryId: category,
      amountCents: cents,
      title: title,
      note: null,
      date: _day(day),
      categoryName: category,
      categoryKey: null,
      categoryIcon: icon,
      isEssential: essential,
    );

/// Everything dated today adds up to RM 420.00 in and RM 212.50 out.
final records = [
  record('1', 'Nasi campur', 'Makanan', 'restaurant', 9800, 0),
  record('2', 'Grab ke kampus', 'Pengangkutan', 'directions_bus', 4250, 0),
  record('3', 'Barang dapur', 'Barang Dapur', 'shopping_cart', 3500, 0),
  record('4', 'Wayang', 'Hiburan', 'movie', 2200, 0, essential: false),
  record('5', 'Cetak laporan FYP', 'Cetakan Tugasan', 'print', 1500, 0),
  record('6', 'Kerja sambilan hujung minggu', 'Kerja Sambilan', 'work', 42000, 0, type: 'income'),
  record('7', 'Buku teks', 'Buku', 'menu_book', 8000, -33),
  record('8', 'Kasut sukan', 'Beli-belah', 'shopping_bag', 16000, -36, essential: false),
];

SavingsGoal goal(String id, String name, int target, int saved, {bool done = false}) => SavingsGoal(
      id: id,
      name: name,
      templateKey: null,
      targetCents: target,
      targetDate: _day(63),
      isCompleted: done,
      savedCents: saved,
    );

/// [spent]: spending in this allowance period (sen), out of RM 900.00.
DashboardData sample({int? spent, bool empty = false}) {
  final tx = spent == null ? records : [record('s', 'Kasut', 'Beli-belah', 'shopping_bag', spent, -3, essential: false)];
  final allowance =
      AllowancePeriod(source: 'ptptn', amountCents: 90000, receivedDate: _day(-14), nextAllowanceDate: _day(16));
  final plan = SemesterPlan(
    id: 'p1',
    name: 'Semester 6',
    startDate: _day(-40),
    endDate: _day(80),
    ptptnScholarshipCents: 400000,
    tuitionCents: 90000,
    accommodationCents: 60000,
  );
  final a = calculateAllowance(period: allowance, transactions: tx, today: _today);
  MonthlyBudget budget(String id, int limit) => MonthlyBudget(
        id: id,
        month: AppDates.firstOfMonth(_today),
        categoryId: id,
        limitCents: limit,
        isAuto: false,
        categoryName: id,
        categoryIcon: 'restaurant',
        categoryKey: null,
      );
  return DashboardData(
    allowance: empty ? null : allowance,
    allowanceSummary: empty ? null : a,
    semesterPlan: empty ? null : plan,
    semesterSummary: empty ? null : calculateSemester(plan: plan, transactions: tx, today: _today),
    survival: empty
        ? null
        : assessSurvival(
            remainingCents: a.remainingCents,
            dailyLimitCents: a.dailyLimitCents,
            plannedDailyCents: a.plannedDailyCents,
            daysRemaining: a.daysRemaining,
          ),
    survivalSource: empty ? null : SurvivalSource.allowance,
    cutBackSuggestion: null,
    thisMonth: empty ? const PeriodTotals(0, 0, 0) : totalsBetween(tx, _today, _today),
    spendingGroups: empty ? const [] : const [GroupTotal(groupFood, 13300, 62.6), GroupTotal(groupOthers, 7950, 37.4)],
    insight: null,
    goals: empty
        ? const []
        : [
            goal('g1', 'Komputer riba baharu untuk projek tahun akhir', 250000, 100000),
            goal('g2', 'Tiket balik kampung', 20000, 20000, done: true),
          ],
    recent: const [],
    budgetStatuses: empty
        ? const []
        : [BudgetStatus(budget('a', 12000), 9800), BudgetStatus(budget('b', 2000), 2200)],
    notifications: const [],
    recurring: const [],
    recurringSuggestions: empty
        ? const []
        : const [
            RecurringSuggestion(
                categoryId: 'x',
                categoryName: 'Bil',
                categoryIcon: 'phone',
                title: 'Prabayar',
                amountCents: 3500,
                dayOfMonth: 5),
          ],
    periodTransactions: empty ? const [] : tx,
    shortcuts: const [],
    quizResults: const [],
  );
}

Future<FakeDashboard> pumpC2(
  WidgetTester tester,
  Widget screen, {
  DashboardData? data,
  AppLanguage language = AppLanguage.en,
  double textScale = 1,
  Size size = const Size(390, 3000),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en)); // back to English for other tests
  final fake = FakeDashboard(data ?? sample());
  await tester.pumpWidget(MultiProvider(
    key: UniqueKey(),
    providers: [
      ChangeNotifierProvider(lazy: false, create: (_) => LanguageProvider(language)),
      ChangeNotifierProvider<DashboardProvider>.value(value: fake),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: language.locale,
      supportedLocales: const [Locale('en'), Locale('ms')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: screen,
    ),
  ));
  await tester.pumpAndSettle();
  return fake;
}

/// Name -> (screen, data).
final Map<String, (Widget Function(), DashboardData Function())> c2Screens = {
  'transactions': (() => HistoryScreen(transactions: FakeTransactions(records)), sample),
  'transactions empty': (() => HistoryScreen(transactions: FakeTransactions(const [])), () => sample(empty: true)),
  'reports': (() => ReportsScreen(transactions: FakeTransactions(records)), sample),
  'reports empty': (() => ReportsScreen(transactions: FakeTransactions(const [])), () => sample(empty: true)),
  'insights': (() => const InsightsDetailScreen(), sample),
  'insights empty': (() => const InsightsDetailScreen(), () => sample(empty: true)),
  'savings': (() => const SavingsGoalsScreen(), sample),
  'savings empty': (() => const SavingsGoalsScreen(), () => sample(empty: true)),
  'goal': (() => const SavingsGoalDetailScreen(goalId: 'g1'), sample),
  'goal completed': (() => const SavingsGoalDetailScreen(goalId: 'g2'), sample),
  'semester': (() => const SemesterDetailScreen(), sample),
  'semester empty': (() => const SemesterDetailScreen(), () => sample(empty: true)),
  'survival': (() => const SurvivalDetailScreen(), sample),
  'survival warning': (() => const SurvivalDetailScreen(), () => sample(spent: 72000)),
  'survival overspent': (() => const SurvivalDetailScreen(), () => sample(spent: 95000)),
  'survival empty': (() => const SurvivalDetailScreen(), () => sample(empty: true)),
};

void main() {
  setUpAll(loadAppFonts);

  for (final e in c2Screens.entries) {
    for (final language in AppLanguage.values) {
      testWidgets('${e.key} fits a small phone with large text (${language.code})', (tester) async {
        // Tall view so the whole page is laid out.
        await pumpC2(tester, e.value.$1(),
            data: e.value.$2(), language: language, textScale: 1.3, size: const Size(320, 4500));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('transactions: totals, and the filters still work', (tester) async {
    await pumpC2(tester, HistoryScreen(transactions: FakeTransactions(records)));
    expect(find.text(Money.format(42000)), findsOneWidget);
    expect(find.text(Money.format(21250)), findsOneWidget);
    expect(find.text('Nasi campur'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoicePill, 'Income'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi campur'), findsNothing);
    expect(find.text('Kerja sambilan hujung minggu'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoicePill, 'All'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoicePill, 'Category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Hiburan'));
    await tester.pumpAndSettle();
    expect(find.text('Wayang'), findsOneWidget);
    expect(find.text('Nasi campur'), findsNothing);
  });

  testWidgets('transactions: search still works', (tester) async {
    await pumpC2(tester, HistoryScreen(transactions: FakeTransactions(records)));
    await tester.enterText(find.byType(TextField), 'grab');
    await tester.pumpAndSettle();
    expect(find.text('Grab ke kampus'), findsOneWidget);
    expect(find.text('Wayang'), findsNothing);
  });

  testWidgets('reports: balance, category shares, and Insights opens', (tester) async {
    await pumpC2(tester, ReportsScreen(transactions: FakeTransactions(records)));
    expect(find.text('Income minus expenses'), findsOneWidget);
    expect(find.text(Money.format(42000 - 21250)), findsOneWidget);
    final food = tester.widget<BarRow>(find.widgetWithText(BarRow, 'Makanan'));
    expect(food.trailing, '46%');
    expect(food.value, closeTo(9800 / 21250, 0.0001));
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.byType(InsightsDetailScreen), findsOneWidget);
  });

  testWidgets('reports: overspent month says so', (tester) async {
    await pumpC2(tester, ReportsScreen(transactions: FakeTransactions([records.first])));
    expect(find.text('Overspent'), findsOneWidget);
    expect(find.text('Income minus expenses'), findsNothing);
  });

  testWidgets('goal: progress, mark as completed, and remove a saving', (tester) async {
    final fake = await pumpC2(tester, const SavingsGoalDetailScreen(goalId: 'g1'));
    expect(find.text('40%'), findsOneWidget);
    expect(find.text(Money.format(150000)), findsOneWidget);

    await tester.tap(find.text('Mark as completed'));
    await tester.pumpAndSettle();
    expect(fake.completedTo, isTrue);

    await tester.tap(find.byTooltip('Remove').first);
    await tester.pumpAndSettle();
    expect(fake.removed, 0); // asks first
    await tester.tap(find.widgetWithText(DangerButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(fake.removed, 1);
  });

  testWidgets('semester: day / week switch changes the chart', (tester) async {
    await pumpC2(tester, const SemesterDetailScreen());
    expect(find.text('W1'), findsOneWidget);
    await tester.tap(find.text('By day'));
    await tester.pumpAndSettle();
    expect(find.text('W1'), findsNothing);
  });

  testWidgets('savings goals: bar shows the progress', (tester) async {
    await pumpC2(tester, const SavingsGoalsScreen());
    final bar = tester.widget<RoundedProgressBar>(find.byType(RoundedProgressBar));
    expect(bar.value, closeTo(0.4, 0.0001));
  });
}
