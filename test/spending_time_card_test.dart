import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/utils/report_calculator.dart';
import 'package:mybudget_flutter/widgets/spending_time_card.dart';
import 'package:provider/provider.dart';

import 'design_a3_test.dart' show loadAppFonts;

// Reports: spending per day and per week (01/01/2027).
List<DayAmount> _days(int count, Map<int, int> cents) =>
    [for (var d = 1; d <= count; d++) DayAmount(DateTime(2027, 1, d), cents[d] ?? 0)];

Future<void> _pump(WidgetTester tester, List<DayAmount> days,
    {AppLanguage language = AppLanguage.en, double width = 390, double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 700);
  addTearDown(tester.view.reset);
  addTearDown(() => LanguageProvider(AppLanguage.en));
  await tester.pumpWidget(ChangeNotifierProvider(
    key: UniqueKey(),
    lazy: false,
    create: (_) => LanguageProvider(language),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [SpendingTimeCard(month: DateTime(2027, 1), days: days)],
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

final _sample = _days(20, {1: 97400, 3: 2500, 5: 12000, 8: 4000, 9: 30000, 12: 1500, 15: 22000, 18: 8000, 20: 5000});

void main() {
  setUpAll(loadAppFonts);

  test('weeks follow the days of the month and add up to its total', () {
    final weeks = weeksOfMonth(_days(31, {1: 100, 7: 200, 8: 300, 28: 400, 29: 500, 31: 600}));
    expect([for (final w in weeks) w.cents], [300, 300, 0, 400, 1100]);
    expect([for (final w in weeks) w.weekStart.day], [1, 8, 15, 22, 29]);
    expect(weeksOfMonth(_days(8, {8: 100})).length, 2);
    expect(weeksOfMonth(const []), isEmpty);
  });

  testWidgets('the first day of a month is a thin bar', (tester) async {
    await _pump(tester, _days(1, {1: 97400}));
    expect(find.text('1 Jan 2027'), findsOneWidget);
    for (final day in [1, 8, 15, 22, 29]) {
      expect(find.text('$day Jan'), findsOneWidget);
    }
    expect(find.text(Money.format(97400)), findsOneWidget);
    final gold = find.byWidgetPredicate((w) =>
        w is Container && w.decoration is BoxDecoration && w.constraints?.maxHeight == 120);
    expect(gold, findsOneWidget);
    expect(tester.getSize(gold).width, lessThan(33));
  });

  testWidgets('tapping a bar shows its amount', (tester) async {
    await _pump(tester, _sample);
    expect(find.text('20 Jan 2027'), findsOneWidget); // latest day with spending
    // The chart is 314 wide (390 less the page and card padding).
    await tester.tapAt(Offset(38 + 314 / 31 * 8.5, tester.getCenter(find.byType(GestureDetector).last).dy));
    await tester.pumpAndSettle();
    expect(find.text('9 Jan 2027'), findsOneWidget);
    expect(find.text(Money.format(30000)), findsOneWidget);
  });

  testWidgets('Week shows weekly totals and the weekly average', (tester) async {
    await _pump(tester, _sample);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly spending'), findsOneWidget);
    expect(find.text('15–21 Jan 2027'), findsOneWidget);
    expect(find.text(Money.format(35000)), findsOneWidget);
    expect(find.textContaining('per week'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text, in both languages', (tester) async {
    for (final language in AppLanguage.values) {
      await _pump(tester, _sample, language: language, width: 320, textScale: 1.3);
      await tester.tap(find.text(language == AppLanguage.ms ? 'Minggu' : 'Week'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a month without spending, or not started, has a message', (tester) async {
    await _pump(tester, _days(5, {}));
    expect(find.text('No expenses in this month.'), findsOneWidget);
    await _pump(tester, const []);
    expect(find.text('This month has not started yet.'), findsOneWidget);
  });
}
