import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/content/learn_content.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/l10n/app_strings.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/learn_topic.dart';
import 'package:mybudget_flutter/models/savings_contribution.dart';
import 'package:mybudget_flutter/models/savings_goal.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/models/student_profile.dart';
import 'package:mybudget_flutter/models/transaction_record.dart';
import 'package:mybudget_flutter/providers/dashboard_provider.dart';
import 'package:mybudget_flutter/providers/profile_provider.dart';
import 'package:mybudget_flutter/screens/learn_screen.dart';
import 'package:mybudget_flutter/screens/profile_screen.dart';
import 'package:mybudget_flutter/screens/quiz_screen.dart';
import 'package:mybudget_flutter/screens/savings_goal_detail_screen.dart';
import 'package:mybudget_flutter/screens/savings_goals_screen.dart';
import 'package:mybudget_flutter/screens/semester_detail_screen.dart';
import 'package:mybudget_flutter/screens/survival_detail_screen.dart';
import 'package:mybudget_flutter/theme/app_colors.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/widgets/dashboard/semester_ring_hero.dart';
import 'package:mybudget_flutter/widgets/design_a.dart';
import 'package:provider/provider.dart';

// Design A3: Profile, Semester, Survival, Savings, Learn and Quiz.
// Sample data only; no Supabase. Layout errors (overflow) fail the tests.

class FakeDashboard extends ChangeNotifier implements DashboardProvider {
  FakeDashboard(this.data);
  @override
  final DashboardData data;
  @override
  int get dataVersion => 1;
  int savedScores = 0;

  @override
  Future<List<SavingsContribution>> fetchContributions(String goalId) async => const [];

  @override
  Future<void> saveQuizResult({required String quizKey, required int score, required int total}) async => savedScores++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeProfile extends ChangeNotifier implements ProfileProvider {
  @override
  StudentProfile? get profile => const StudentProfile(
        id: 'u1',
        fullName: 'Nur Aisyah binti Abdul Rahman',
        email: 'aisyah@example.com',
        university: 'Universiti Pendidikan Sultan Idris (UPSI)',
        programme: 'Ijazah Sarjana Muda Kejuruteraan Perisian',
        yearOfStudy: 3,
        currentSemester: 6,
        mainFinancialSource: 'ptptn',
      );
  @override
  bool get isLoading => false;
  @override
  String? get error => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SavingsGoal goal(String id, String name, int target, int saved, {bool done = false}) => SavingsGoal(
      id: id,
      name: name,
      templateKey: null,
      targetCents: target,
      targetDate: AppDates.today().add(const Duration(days: 60)),
      isCompleted: done,
      savedCents: saved,
    );

/// [spent] is this period's spending in sen, out of an RM900 allowance.
DashboardData sampleData({int spent = 30000}) {
  final today = AppDates.today();
  DateTime d(int days) => DateTime(today.year, today.month, today.day + days);
  final allowance = AllowancePeriod(source: 'ptptn', amountCents: 90000, receivedDate: d(-14), nextAllowanceDate: d(16));
  final plan = SemesterPlan(
    id: 'p1',
    name: 'Sem 6',
    startDate: d(-40),
    endDate: d(80),
    ptptnScholarshipCents: 400000,
    tuitionCents: 90000,
    accommodationCents: 60000,
  );
  final tx = [
    TransactionRecord(
      id: 't1',
      type: 'expense',
      categoryId: 'c1',
      amountCents: spent,
      title: 'Shoes',
      note: null,
      date: d(-3),
      categoryName: 'Shopping',
      categoryKey: 'shopping',
      categoryIcon: 'shopping_bag',
      isEssential: false,
    ),
  ];
  final a = calculateAllowance(period: allowance, transactions: tx, today: today);
  return DashboardData(
    allowance: allowance,
    allowanceSummary: a,
    semesterPlan: plan,
    semesterSummary: calculateSemester(plan: plan, transactions: tx, today: today),
    survival: assessSurvival(
      remainingCents: a.remainingCents,
      dailyLimitCents: a.dailyLimitCents,
      plannedDailyCents: a.plannedDailyCents,
      daysRemaining: a.daysRemaining,
    ),
    survivalSource: SurvivalSource.allowance,
    cutBackSuggestion: null,
    thisMonth: const PeriodTotals(0, 0, 0),
    spendingGroups: const [],
    insight: null,
    goals: [
      goal('g1', 'Laptop baharu', 250000, 100000),
      goal('g2', 'Tiket balik kampung', 20000, 20000, done: true),
    ],
    recent: const [],
    budgetStatuses: const [],
    notifications: const [],
    recurring: const [],
    recurringSuggestions: const [],
    periodTransactions: tx,
    shortcuts: const [],
    quizResults: [QuizResult(quizKey: learnTopics.first.key, score: 4, total: 5, completedAt: today)],
  );
}

Future<FakeDashboard> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  AppLanguage language = AppLanguage.en,
  DashboardData? data,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en)); // back to English for other tests
  final dashboard = FakeDashboard(data ?? sampleData());
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(lazy: false, create: (_) => LanguageProvider(language)),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => FakeProfile()),
      ChangeNotifierProvider<DashboardProvider>.value(value: dashboard),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: language.locale,
      supportedLocales: [for (final l in AppLanguage.values) l.locale],
      localizationsDelegates: const [
        S.delegate,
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
  return dashboard;
}

final Map<String, Widget Function()> a3Screens = {
  'profile': () => ProfileScreen(onGoToTab: (_) {}),
  'semester': () => const SemesterDetailScreen(),
  'survival': () => const SurvivalDetailScreen(),
  'savings': () => const SavingsGoalsScreen(),
  'goal': () => const SavingsGoalDetailScreen(goalId: 'g1'),
  'learn': () => const LearnScreen(),
  'quiz': () => QuizScreen(topicKey: learnTopics.first.key),
};

/// The value of the first (big) ring on the screen.
double ringValue(WidgetTester tester) => tester.widget<BigRing>(find.byType(BigRing).first).value;

/// The real fonts, so text widths match the phone.
Future<void> loadAppFonts() async {
  for (final (family, files) in [
    (AppFonts.body, ['DMSans-Regular', 'DMSans-Medium', 'DMSans-Bold']),
    (AppFonts.display, ['Syne-SemiBold', 'Syne-Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final entry in a3Screens.entries) {
    for (final language in AppLanguage.values) {
      testWidgets('${entry.key} fits a small phone with large text (${language.code})', (tester) async {
        // Tall view so the whole page is laid out, not only the first part.
        await pumpScreen(tester, entry.value(),
            language: language, textScale: 1.3, size: const Size(360, 3000));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('semester screen uses the ring and keeps the plan breakdown', (tester) async {
    await pumpScreen(tester, const SemesterDetailScreen(), size: const Size(360, 3000));
    expect(find.byType(SemesterRingHero), findsOneWidget);
    expect(find.text('Spendable for the semester'), findsOneWidget);
    expect(find.text('Delete semester plan'), findsOneWidget);
  });

  testWidgets('survival: healthy, and the amount in red when overspent', (tester) async {
    await pumpScreen(tester, const SurvivalDetailScreen());
    expect(find.text(Money.format(60000)), findsOneWidget); // 900 − 300
    expect(find.text('On track'), findsOneWidget);

    await pumpScreen(tester, const SurvivalDetailScreen(), data: sampleData(spent: 95000));
    expect(find.text('Overspent'), findsOneWidget);
    final amount = tester.widget<Text>(find.text(Money.format(5000)));
    expect(amount.style!.color, AppColors.red);
  });

  testWidgets('savings: the total counts all goals; a goal opens its details', (tester) async {
    await pumpScreen(tester, const SavingsGoalsScreen());
    expect(find.text(Money.format(120000)), findsOneWidget);
    await tester.tap(find.text('Laptop baharu'));
    await tester.pumpAndSettle();
    expect(find.text('40%'), findsOneWidget);
    expect(find.byType(SavingsGoalDetailScreen), findsOneWidget);
  });

  testWidgets('learn ring counts completed topics', (tester) async {
    await pumpScreen(tester, const LearnScreen());
    expect(find.text('1 / ${learnTopics.length}'), findsOneWidget);
    expect(ringValue(tester), closeTo(1 / learnTopics.length, 0.001));
  });

  testWidgets('quiz: all correct answers end with a full ring and a saved score', (tester) async {
    final topic = learnTopics.first;
    final dashboard = await pumpScreen(tester, QuizScreen(topicKey: topic.key), size: const Size(360, 1600));
    for (var i = 0; i < topic.quiz.length; i++) {
      final q = topic.quiz[i];
      await tester.tap(find.text(q.options[q.answer]));
      await tester.pump();
      await tester.tap(find.text('Check answer'));
      await tester.pump();
      await tester.tap(find.text(i + 1 < topic.quiz.length ? 'Next question' : 'See my score'));
      await tester.pumpAndSettle();
    }
    expect(find.text('${topic.quiz.length} / ${topic.quiz.length}'), findsOneWidget);
    expect(ringValue(tester), 1);
    expect(dashboard.savedScores, 1);
  });
}
