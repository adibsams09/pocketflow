import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/models/allowance_period.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/widgets/dashboard/allowance_tracker_card.dart';
import 'package:provider/provider.dart';

// The Allowance screen must show the same daily limit as Home when the
// semester limit is lower (01/01/2027).
final _today = DateTime(2027, 1, 1);
final _period = AllowancePeriod(
  source: 'ptptn',
  amountCents: 300000,
  receivedDate: DateTime(2026, 12, 24),
  nextAllowanceDate: DateTime(2027, 5, 4),
);

SemesterSummary _semester({int tuition = 0}) => calculateSemester(
      plan: SemesterPlan(
        name: 'Semester 2',
        startDate: DateTime(2026, 12, 24),
        endDate: DateTime(2027, 5, 4),
        ptptnScholarshipCents: 400000,
        tuitionCents: tuition,
      ),
      transactions: const [],
      today: _today,
    );

Future<void> _pump(WidgetTester tester, SemesterSummary? semester, {AppLanguage language = AppLanguage.en}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 1400);
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en));
  await tester.pumpWidget(ChangeNotifierProvider(
    key: UniqueKey(),
    lazy: false,
    create: (_) => LanguageProvider(language),
    child: MaterialApp(
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: AllowanceTrackerCard(
            allowance: _period,
            summary: calculateAllowance(period: _period, transactions: const [], today: _today),
            semester: semester,
            onSetUp: () {},
            onRecordNew: () {},
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  // RM3,000 over the 123 days left = RM24.39 a day from the allowance alone.
  testWidgets('a lower semester limit is shown, with the reason', (tester) async {
    await _pump(tester, _semester(tuition: 375200)); // RM248 over 124 days
    expect(find.textContaining('2.00', findRichText: true), findsOneWidget);
    expect(find.textContaining('24.39', findRichText: true), findsNothing);
    expect(find.text('124 days until the semester ends'), findsOneWidget);
    expect(find.text('After semester fees, bills and savings'), findsOneWidget);
  });

  testWidgets('the same in Malay', (tester) async {
    await _pump(tester, _semester(tuition: 375200), language: AppLanguage.ms);
    expect(find.text('Selepas yuran, bil dan simpanan semester'), findsOneWidget);
  });

  testWidgets('the allowance limit stays when it is lower, or without a plan', (tester) async {
    for (final semester in [_semester(), null]) {
      await _pump(tester, semester);
      expect(find.textContaining('24.39', findRichText: true), findsOneWidget);
      expect(find.text('123 days until your next allowance'), findsOneWidget);
      expect(find.byIcon(Icons.school_outlined), findsNothing);
    }
  });
}
