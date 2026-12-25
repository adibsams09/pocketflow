import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/transaction_category.dart';
import 'package:mybudget_flutter/models/monthly_budget.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/providers/dashboard_provider.dart';
import 'package:mybudget_flutter/repositories/budget_repository.dart';
import 'package:mybudget_flutter/repositories/transaction_repository.dart';
import 'package:mybudget_flutter/screens/budget_screen.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/auto_budget.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/widgets/budget_cards.dart';
import 'package:provider/provider.dart';

import 'design_c1_test.dart' show loadAppFonts;

// Phase C2 (25/12/2026): Budget tab. Sample data only; no Supabase.

final _today = AppDates.today();
final _month = AppDates.firstOfMonth(_today);

class FakeBudgets implements BudgetRepository {
  FakeBudgets(this.list);
  final List<MonthlyBudget> list;
  @override
  Future<List<MonthlyBudget>> fetchForMonth(DateTime month) async => list;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeTransactions implements TransactionRepository {
  FakeTransactions(this.list);
  final List<TransactionRecord> list;
  @override
  Future<List<TransactionRecord>> fetchBetween(DateTime from, DateTime to) async => list;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDashboard extends ChangeNotifier implements DashboardProvider {
  FakeDashboard(this.data);
  @override
  final DashboardData data;
  @override
  int get dataVersion => 1;
  bool? toggledTo;
  int resets = 0;
  @override
  List<TransactionCategory> categoriesOfType(String type) => const [];
  @override
  Future<void> setAutoBudgetEnabled(bool enabled) async => toggledTo = enabled;
  @override
  Future<void> resetMonthBudgetsToAuto(DateTime month) async => resets++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AutoBudgetResult autoResult({int goalCents = 60000}) => calculateAutoBudget(
      allowance: AllowancePeriod(
        source: 'family',
        amountCents: 90000,
        receivedDate: _today,
        nextAllowanceDate: _today.add(const Duration(days: 30)),
      ),
      plan: null,
      goals: [
        SavingsGoal(
          id: 'g1',
          name: 'Laptop baharu untuk projek tahun akhir',
          templateKey: null,
          targetCents: goalCents,
          targetDate: _today.add(const Duration(days: 85)),
          isCompleted: false,
          savedCents: 0,
        ),
      ],
      transactions: const [],
      today: _today,
    )!;

SavingsProjection projection(AutoBudgetResult r) => SavingsProjection(
      semesterEnd: DateTime(2027, 3, 15),
      totalMonths: 5,
      remainingMonths: 3,
      targetCents: r.savingsTargetCents,
      pastMonths: [
        MonthSaving(DateTime(2026, 10), 25000, true),
        MonthSaving(DateTime(2026, 11), 9000, false),
      ],
    );

DashboardData data({bool on = true, AutoBudgetResult? result}) => DashboardData(
      allowance: null,
      allowanceSummary: null,
      semesterPlan: null,
      semesterSummary: null,
      survival: null,
      survivalSource: null,
      cutBackSuggestion: null,
      thisMonth: const PeriodTotals(0, 0, 0),
      spendingGroups: const [],
      insight: null,
      goals: const [],
      recent: const [],
      budgetStatuses: const [],
      notifications: const [],
      recurring: const [],
      recurringSuggestions: const [],
      periodTransactions: const [],
      shortcuts: const [],
      quizResults: const [],
      autoBudgetEnabled: on,
      autoBudget: result,
      savingsProjection: result == null ? null : projection(result),
    );

MonthlyBudget budget(String? cat, String? name, String? icon, int limit, {bool auto = false}) => MonthlyBudget(
      id: 'b-$cat',
      month: _month,
      categoryId: cat,
      limitCents: limit,
      isAuto: auto,
      categoryName: name,
      categoryIcon: icon,
      categoryKey: null,
    );

TransactionRecord spend(String cat, String name, String icon, int cents) => TransactionRecord(
      id: 't-$cat',
      type: 'expense',
      categoryId: cat,
      amountCents: cents,
      title: name,
      note: null,
      date: _today,
      categoryName: name,
      categoryKey: null,
      categoryIcon: icon,
      isEssential: false,
    );

final fullBudgets = [
  budget(null, null, null, 67500, auto: true),
  budget('food', 'Makanan & Minuman di Kampus', 'restaurant', 12000),
  budget('bus', 'Pengangkutan', 'directions_bus', 8000),
  budget('fun', 'Hiburan', 'movie', 2000),
];
final spending = [
  spend('food', 'Makanan & Minuman di Kampus', 'restaurant', 9800),
  spend('bus', 'Pengangkutan', 'directions_bus', 4250),
  spend('fun', 'Hiburan', 'movie', 2200),
  spend('print', 'Cetakan Tugasan', 'print', 1500),
];

Future<FakeDashboard> pumpBudget(
  WidgetTester tester, {
  DashboardData? dashboard,
  List<MonthlyBudget>? budgets,
  AppLanguage language = AppLanguage.en,
  double textScale = 1,
  Size size = const Size(390, 3000),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en)); // back to English for other tests
  final fake = FakeDashboard(dashboard ?? data(result: autoResult()));
  await tester.pumpWidget(MultiProvider(
    key: UniqueKey(),
    providers: [
      ChangeNotifierProvider(lazy: false, create: (_) => LanguageProvider(language)),
      ChangeNotifierProvider<DashboardProvider>.value(value: fake),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: Locale(language.code),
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
      home: BudgetScreen(budgets: FakeBudgets(budgets ?? fullBudgets), transactions: FakeTransactions(spending)),
    ),
  ));
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  setUpAll(loadAppFonts);

  final states = <String, (DashboardData, List<MonthlyBudget>)>{
    'automatic on': (data(result: autoResult()), fullBudgets),
    'goals too big': (data(result: autoResult(goalCents: 900000)), fullBudgets),
    'automatic off': (data(on: false, result: autoResult()), fullBudgets),
    'nothing set': (data(on: false), const []),
    'no allowance': (data(), const []),
  };
  for (final e in states.entries) {
    for (final language in AppLanguage.values) {
      testWidgets('Budget (${e.key}) fits a small phone with large text (${language.code})', (tester) async {
        await pumpBudget(tester,
            dashboard: e.value.$1, budgets: e.value.$2, language: language, textScale: 1.3, size: const Size(320, 4500));
        final details = find.text(language == AppLanguage.ms ? 'Cara pengiraan' : 'How it is calculated');
        if (details.evaluate().isNotEmpty) {
          await tester.tap(details);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('automatic budget shows the split; the calculation opens on tap', (tester) async {
    final r = autoResult();
    await pumpBudget(tester);
    final card = find.byType(AutoBudgetCard);
    Finder inCard(String text) => find.descendant(of: card, matching: find.text(text));

    expect(inCard(Money.format(r.moneyMonthlyCents)), findsOneWidget);
    expect(inCard(Money.format(r.spendableCents)), findsOneWidget);
    expect(inCard(Money.format(r.savingsCents)), findsOneWidget);
    expect(inCard('Allowance (per month)'), findsNothing);

    await tester.tap(find.text('How it is calculated'));
    await tester.pumpAndSettle();
    expect(inCard('Allowance (per month)'), findsOneWidget);
    expect(inCard('+${Money.format(r.allowanceMonthlyCents)}'), findsOneWidget);
    expect(inCard('−${Money.format(r.savingsCents)}'), findsOneWidget);
    expect(inCard('Laptop baharu untuk projek tahun akhir'), findsOneWidget);
  });

  testWidgets('the switch and the reset button still work', (tester) async {
    final fake = await pumpBudget(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(fake.toggledTo, isFalse);

    await tester.tap(find.text('Reset all to automatic (3 set by you)'));
    await tester.pumpAndSettle();
    expect(fake.resets, 1);
  });

  testWidgets('overall card: amount left, and over the limit', (tester) async {
    await pumpBudget(tester);
    final card = find.byType(OverallBudgetCard);
    expect(find.descendant(of: card, matching: find.text(Money.format(67500 - 17750))), findsOneWidget);

    await pumpBudget(tester, budgets: [budget(null, null, null, 10000)]);
    expect(find.descendant(of: card, matching: find.text('Over by')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(Money.format(7750))), findsOneWidget);
  });

  for (final (language, title, start, close) in [
    (AppLanguage.en, 'Spending without a budget', 'This is money you spent', 'Got it'),
    (AppLanguage.ms, 'Perbelanjaan tanpa bajet', 'Ini ialah wang yang anda belanjakan', 'Faham'),
  ]) {
    testWidgets('the question mark explains spending without a budget (${language.code})', (tester) async {
      await pumpBudget(tester, language: language, textScale: 1.3, size: const Size(320, 4500));
      expect(find.textContaining(start), findsNothing);
      await tester.tap(find.byIcon(Icons.help_outline));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(title), findsNWidgets(2)); // the card and the dialog
      expect(find.textContaining(start), findsOneWidget);
      await tester.tap(find.text(close));
      await tester.pumpAndSettle();
      expect(find.textContaining(start), findsNothing);
    });
  }
}
