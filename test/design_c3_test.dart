import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/content/learn_content.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/app_notification.dart';
import 'package:mybudget_flutter/models/notification_settings.dart';
import 'package:mybudget_flutter/models/recurring_transaction.dart';
import 'package:mybudget_flutter/models/shared_expense.dart';
import 'package:mybudget_flutter/models/transaction_category.dart';
import 'package:mybudget_flutter/providers/dashboard_provider.dart';
import 'package:mybudget_flutter/providers/profile_provider.dart';
import 'package:mybudget_flutter/screens/allowance_detail_screen.dart';
import 'package:mybudget_flutter/screens/allowance_form_screen.dart';
import 'package:mybudget_flutter/screens/article_screen.dart';
import 'package:mybudget_flutter/screens/budget_form_sheet.dart';
import 'package:mybudget_flutter/screens/categories_screen.dart';
import 'package:mybudget_flutter/screens/category_form_sheet.dart';
import 'package:mybudget_flutter/screens/edit_profile_screen.dart';
import 'package:mybudget_flutter/screens/forgot_password_screen.dart';
import 'package:mybudget_flutter/screens/learn_screen.dart';
import 'package:mybudget_flutter/screens/login_screen.dart';
import 'package:mybudget_flutter/screens/notification_settings_screen.dart';
import 'package:mybudget_flutter/screens/notifications_screen.dart';
import 'package:mybudget_flutter/screens/privacy_security_screen.dart';
import 'package:mybudget_flutter/screens/profile_screen.dart';
import 'package:mybudget_flutter/screens/quick_add_sheet.dart';
import 'package:mybudget_flutter/screens/quiz_screen.dart';
import 'package:mybudget_flutter/screens/recurring_form_screen.dart';
import 'package:mybudget_flutter/screens/recurring_list_screen.dart';
import 'package:mybudget_flutter/screens/register_screen.dart';
import 'package:mybudget_flutter/screens/reset_data_dialog.dart';
import 'package:mybudget_flutter/screens/savings_contribution_sheet.dart';
import 'package:mybudget_flutter/screens/savings_goal_form_screen.dart';
import 'package:mybudget_flutter/screens/savings_target_sheet.dart';
import 'package:mybudget_flutter/screens/semester_plan_form_screen.dart';
import 'package:mybudget_flutter/screens/setup_wizard_screen.dart';
import 'package:mybudget_flutter/screens/shared_expense_screen.dart';
import 'package:mybudget_flutter/screens/transaction_form_screen.dart';
import 'package:mybudget_flutter/screens/welcome_screen.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/auto_budget.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/widgets/design_a.dart';
import 'package:mybudget_flutter/widgets/form_fields.dart';
import 'package:provider/provider.dart';

import 'design_a3_test.dart' show FakeProfile;
import 'design_c1_test.dart' show loadAppFonts;
import 'design_c2_screens_test.dart' show FakeDashboard, goal, record, sample;

// Phase C3 (25/12/2026): sign-in, setup, Learn, Quiz, Profile, and every form,
// bottom sheet and dialog. Sample data only; no Supabase.

final _today = AppDates.today();
DateTime _day(int offset) => DateTime(_today.year, _today.month, _today.day + offset);

TransactionCategory _category(String id, String type, String name, String icon,
        {bool custom = false, bool essential = true}) =>
    TransactionCategory(
      id: id,
      userId: custom ? 'u1' : null,
      type: type,
      key: null,
      name: name,
      icon: icon,
      isEssential: essential,
      sortOrder: 0,
    );

final _categories = [
  _category('food', 'expense', 'Makanan kampus', 'restaurant'),
  _category('bus', 'expense', 'Pengangkutan', 'directions_bus'),
  _category('fun', 'expense', 'Hiburan', 'movie', essential: false),
  _category('book', 'expense', 'Buku & alat tulis', 'menu_book'),
  _category('club', 'expense', 'Yuran kelab fotografi universiti', 'category', custom: true, essential: false),
  _category('pay', 'income', 'Elaun', 'work'),
  _category('tutor', 'income', 'Tuisyen hujung minggu', 'work', custom: true),
];

RecurringTransaction _recurring(String id, String title, {bool active = true}) => RecurringTransaction(
      id: id,
      type: 'expense',
      categoryId: 'food',
      amountCents: 4500,
      title: title,
      frequency: RecurringFrequency.monthly,
      startDate: _day(-20),
      nextDueDate: _day(10),
      isActive: active,
      categoryIcon: 'phone',
    );

AppNotification _notification(String id, String type, {bool read = false}) => AppNotification(
      id: id,
      type: type,
      title: 'Bajet hampir habis',
      message: 'Makanan: RM 98.00 daripada RM 120.00 sudah dibelanjakan bulan ini.',
      dedupeKey: id,
      isRead: read,
      createdAt: _day(-1),
    );

AllowancePeriod _allowance({String? incomeId}) => AllowancePeriod(
      id: 'a1',
      source: 'ptptn',
      amountCents: 90000,
      receivedDate: _day(-14),
      nextAllowanceDate: _day(16),
      autoRenew: true,
      incomeTransactionId: incomeId,
    );

class C3Dashboard extends FakeDashboard {
  C3Dashboard({this.empty = false}) : super(sample(empty: empty));
  final bool empty;
  final calls = <String>[];
  RecurringTransaction? savedRecurring;

  @override
  bool get isLoading => false;
  @override
  String? get error => null;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> ensureCategories({bool force = false}) async {}
  @override
  List<TransactionCategory> get categories => _categories;
  @override
  List<TransactionCategory> categoriesOfType(String type) =>
      [for (final c in _categories) if (c.type == type && !(empty && c.isCustom)) c];
  @override
  NotificationSettings get notificationSettings => const NotificationSettings();
  @override
  DashboardData get data {
    final d = super.data;
    return DashboardData(
      allowance: empty ? null : _allowance(incomeId: 'i1'),
      allowanceSummary: d.allowanceSummary,
      semesterPlan: d.semesterPlan,
      semesterSummary: d.semesterSummary,
      survival: d.survival,
      survivalSource: d.survivalSource,
      cutBackSuggestion: d.cutBackSuggestion,
      thisMonth: d.thisMonth,
      spendingGroups: d.spendingGroups,
      insight: d.insight,
      goals: d.goals,
      recent: d.recent,
      budgetStatuses: d.budgetStatuses,
      notifications: empty
          ? const []
          : [_notification('n1', 'budget'), _notification('n2', 'semester'), _notification('n3', 'budget', read: true)],
      recurring: empty ? const [] : [_recurring('r1', 'Pelan data telefon'), _recurring('r2', 'Gim', active: false)],
      recurringSuggestions: d.recurringSuggestions,
      periodTransactions: d.periodTransactions,
      shortcuts: d.shortcuts,
      quizResults: d.quizResults,
    );
  }

  @override
  Future<List<AllowancePeriod>> fetchAllowanceHistory() async => empty ? const [] : [_allowance(), _allowance()];
  @override
  Future<List<SharedExpense>> fetchSharedExpenses() async => empty
      ? const []
      : [
          for (final saved in [null, 't1'])
            SharedExpense(
              id: 's$saved',
              description: 'Bil elektrik rumah sewa November',
              expenseType: 'electricity',
              totalCents: 12050,
              participants: 4,
              shareCents: 3012,
              createdAt: _day(-3),
              savedTransactionId: saved,
            ),
        ];
  @override
  Future<String?> addTransaction({
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
    RecurringFrequency? repeat,
  }) async {
    calls.add('$type $categoryId $amountCents ${repeat?.name}');
    return 'new';
  }

  @override
  Future<void> saveRecurring(RecurringTransaction item) async => savedRecurring = item;
  @override
  Future<void> setRecurringActive(RecurringTransaction item, bool active) async => calls.add('${item.id} $active');
  @override
  Future<void> acceptSuggestion(suggestion) async => calls.add('accept');
  @override
  void dismissSuggestion(suggestion) => calls.add('dismiss');
  @override
  Future<void> markAllNotificationsRead() async => calls.add('all read');
  @override
  Future<void> resetAllData() async => calls.add('reset');
  @override
  Future<bool> deleteAllowance(String id, {required bool deleteIncome}) async {
    calls.add('delete $id $deleteIncome');
    return false;
  }
}

AutoBudgetResult _autoBudget(int target) => AutoBudgetResult(
      allowanceMonthlyCents: 90000,
      semesterMonthlyCents: 60000,
      moneyMonthlyCents: 150000,
      goalSavings: const [],
      goalSavingsCents: 0,
      goalsCapped: false,
      savingsTargetCents: target,
      isCustomTarget: true,
      advice: savingsAdvice(150000),
      savingsCents: target,
      spendableCents: 150000 - target,
    );

Future<C3Dashboard> pumpC3(
  WidgetTester tester,
  Widget screen, {
  bool empty = false,
  AppLanguage language = AppLanguage.en,
  double textScale = 1,
  Size size = const Size(390, 2400),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en)); // back to English for other tests
  final fake = C3Dashboard(empty: empty);
  await tester.pumpWidget(MultiProvider(
    key: UniqueKey(),
    providers: [
      ChangeNotifierProvider(lazy: false, create: (_) => LanguageProvider(language)),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => FakeProfile()),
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

/// Opens a sheet or dialog straight away on an empty screen.
class Opener extends StatefulWidget {
  final void Function(BuildContext context) open;
  const Opener(this.open, {super.key});

  @override
  State<Opener> createState() => _OpenerState();
}

class _OpenerState extends State<Opener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

final Map<String, Widget Function()> c3Screens = {
  'welcome': () => const WelcomeScreen(),
  'login': () => const LoginScreen(),
  'register': () => const RegisterScreen(),
  'forgot password': () => const ForgotPasswordScreen(),
  'setup wizard': () => const SetupWizardScreen(),
  'learn': () => const LearnScreen(),
  'article': () => ArticleScreen(topicKey: learnTopics.first.key),
  'quiz': () => QuizScreen(topicKey: learnTopics.first.key),
  'profile': () => ProfileScreen(onGoToTab: (_) {}),
  'edit profile': () => EditProfileScreen(profile: FakeProfile().profile!),
  'transaction': () => const TransactionFormScreen(),
  'transaction edit': () =>
      TransactionFormScreen(existing: record('i1', 'Elaun', 'pay', 'work', 90000, -14, type: 'income')),
  'allowance form': () => const AllowanceFormScreen(),
  'allowance edit': () => AllowanceFormScreen(existing: _allowance()),
  'allowance': () => const AllowanceDetailScreen(),
  'semester form': () => const SemesterPlanFormScreen(),
  'semester edit': () => SemesterPlanFormScreen(existing: sample().semesterPlan),
  'recurring form': () => const RecurringFormScreen(),
  'recurring edit': () => RecurringFormScreen(existing: _recurring('r1', 'Pelan data')),
  'recurring list': () => const RecurringListScreen(),
  'goal form': () => const SavingsGoalFormScreen(),
  'goal edit': () => SavingsGoalFormScreen(existing: goal('g1', 'Laptop', 250000, 100000)),
  'shared expense': () => const SharedExpenseScreen(),
  'categories': () => const CategoriesScreen(),
  'notifications': () => const NotificationsScreen(),
  'notification settings': () => const NotificationSettingsScreen(),
  'privacy': () => const PrivacySecurityScreen(),
  'quick add': () => const Opener(showQuickAddSheet),
  'budget sheet': () => Opener((c) => showBudgetFormSheet(c, month: _today, availableCategories: _categories)),
  'budget sheet edit': () =>
      Opener((c) => showBudgetFormSheet(c, month: _today, existing: sample().budgetStatuses.first.budget, autoOn: true)),
  'category sheet': () => Opener((c) => showCategoryFormSheet(c, type: 'expense')),
  'contribution sheet': () =>
      Opener((c) => showSavingsContributionSheet(c, goal('g1', 'Komputer riba untuk projek akhir', 250000, 100000))),
  'target sheet': () => Opener((c) => showSavingsTargetSheet(c, _autoBudget(20000))),
  'target sheet too high': () => Opener((c) => showSavingsTargetSheet(c, _autoBudget(90000))),
  'reset dialog': () => const Opener(showResetDataDialog),
  'confirm dialog': () => Opener((c) => showConfirmDialog(c,
      title: 'Padam transaksi berulang ini?', message: 'Rekod lama tidak dipadam.', confirmLabel: 'Padam transaksi')),
};

/// Screens that look different without any records.
const c3EmptyScreens = ['allowance', 'recurring list', 'shared expense', 'categories', 'notifications', 'learn'];

void main() {
  setUpAll(loadAppFonts);

  for (final language in AppLanguage.values) {
    for (final e in c3Screens.entries) {
      for (final empty in [false, if (c3EmptyScreens.contains(e.key)) true]) {
        testWidgets('${e.key}${empty ? ' (empty)' : ''} fits a small phone with large text (${language.code})',
            (tester) async {
          await pumpC3(tester, e.value(),
              empty: empty, language: language, textScale: 1.3, size: const Size(320, 4000));
          expect(tester.takeException(), isNull);
          if (e.value() is Opener) expect(find.byType(ModalBarrier), findsWidgets);
        });
      }
    }
  }

  testWidgets('quick add on a short phone scrolls instead of overflowing', (tester) async {
    await pumpC3(tester, const Opener(showQuickAddSheet), size: const Size(320, 480), textScale: 1.3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick add: checks the amount, then saves', (tester) async {
    final fake = await pumpC3(tester, const Opener(showQuickAddSheet));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fake.calls, isEmpty);
    expect(find.byType(FieldError), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '12.50');
    await tester.tap(find.widgetWithText(ChoicePill, 'Pengangkutan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fake.calls, ['expense bus 1250 null']);
  });

  testWidgets('quick add: "Full form" opens the full form with the same type', (tester) async {
    await pumpC3(tester, Opener((c) => showQuickAddSheet(c, isExpense: false)));
    await tester.tap(find.text('Full form'));
    await tester.pumpAndSettle();
    expect(tester.widget<TransactionFormScreen>(find.byType(TransactionFormScreen)).initialIsExpense, isFalse);
  });

  testWidgets('transaction form: type, category and repeat are saved', (tester) async {
    final fake = await pumpC3(tester, const TransactionFormScreen());
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoicePill, 'Makanan kampus'), findsNothing);
    await tester.tap(find.widgetWithText(ChoicePill, 'Elaun'));
    await tester.enterText(find.byType(TextFormField).first, '300');
    await tester.tap(find.text('Every month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(fake.calls, ['income pay 30000 monthly']);
  });

  testWidgets('recurring form: weekly is saved; changing the type clears the category', (tester) async {
    final fake = await pumpC3(tester, RecurringFormScreen(existing: _recurring('r1', 'Pelan data')));
    await tester.tap(find.text('Every week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(fake.savedRecurring!.frequency, RecurringFrequency.weekly);
    expect(fake.savedRecurring!.categoryId, 'food');

    final second = await pumpC3(tester, RecurringFormScreen(existing: _recurring('r1', 'Pelan data')));
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(second.savedRecurring, isNull);
  });

  testWidgets('recurring list: pause, and both suggestion buttons', (tester) async {
    final fake = await pumpC3(tester, const RecurringListScreen());
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not recurring'));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Add'));
    await tester.pumpAndSettle();
    expect(fake.calls, ['r1 false', 'dismiss', 'accept']);
  });

  testWidgets('split bill: the result follows the total and the number of people', (tester) async {
    await pumpC3(tester, const SharedExpenseScreen());
    await tester.enterText(find.widgetWithText(TextFormField, '0.00'), '90');
    await tester.pumpAndSettle();
    expect(find.text(Money.format(4500)), findsOneWidget);
    await tester.tap(find.byTooltip('More people'));
    await tester.pumpAndSettle();
    expect(find.text(Money.format(3000)), findsOneWidget);
    await tester.tap(find.byTooltip('Fewer people'));
    await tester.pumpAndSettle();
    expect(tester.widget<CircleButton>(find.widgetWithIcon(CircleButton, Icons.remove)).onPressed, isNull);
  });

  testWidgets('notifications: unread first, and mark all as read', (tester) async {
    final fake = await pumpC3(tester, const NotificationsScreen());
    expect(find.text('Already read'), findsOneWidget);
    await tester.tap(find.byType(QuietButton));
    await tester.pumpAndSettle();
    expect(fake.calls, ['all read']);
  });

  testWidgets('reset data: the button works only after the word is typed', (tester) async {
    final fake = await pumpC3(tester, const Opener(showResetDataDialog));
    DangerButton button() => tester.widget<DangerButton>(find.byType(DangerButton));
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'WRONG');
    await tester.pumpAndSettle();
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), resetConfirmWord);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DangerButton));
    await tester.pumpAndSettle();
    expect(fake.calls, ['reset']);
  });

  testWidgets('allowance: delete asks first and can keep the income record', (tester) async {
    final fake = await pumpC3(tester, const AllowanceDetailScreen());
    await tester.tap(find.byType(DangerTextButton));
    await tester.pumpAndSettle();
    expect(fake.calls, isEmpty);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DangerButton));
    await tester.pumpAndSettle();
    expect(fake.calls, ['delete a1 false']);
  });

  testWidgets('savings target: too high offers the reasonable amount', (tester) async {
    await pumpC3(tester, Opener((c) => showSavingsTargetSheet(c, _autoBudget(90000))));
    expect(find.text('Save anyway'), findsOneWidget);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('Save anyway'), findsNothing);
    expect(find.text('300.00'), findsOneWidget);
  });
}
