import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/theme/app_colors.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/utils/money.dart';
import 'package:mybudget_flutter/widgets/dashboard/semester_ring_hero.dart';

// 25/12/2026: Home hero in design A (big ring + Day/Week/Month).

final plan = SemesterPlan(
  name: 'Sem 2',
  startDate: DateTime(2026, 12, 3),
  endDate: DateTime(2027, 4, 1),
  tuitionCents: 0,
  accommodationCents: 0,
);

SemesterSummary summaryOn(DateTime day) => calculateSemester(plan: plan, transactions: const [], today: day);

void main() {
  test('weekly and monthly limits follow the daily limit', () {
    final s = summaryOn(DateTime(2026, 12, 21));
    expect(s.weeklyLimitCents, s.dailyLimitCents * 7);
    expect(s.monthlyLimitCents, s.dailyLimitCents * 30);
  });

  test('left fraction stays between 0 and 1', () {
    final s = summaryOn(DateTime(2026, 12, 21));
    final f = SemesterRingHero.leftFraction(s);
    expect(f, inInclusiveRange(0.0, 1.0));
  });

  testWidgets('Day / Week / Month switch the amount', (tester) async {
    final s = summaryOn(DateTime(2026, 12, 21));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: SingleChildScrollView(child: SemesterRingHero(plan: plan, summary: s, onEdit: () {}))),
    ));
    expect(find.text('Left this semester'), findsOneWidget);
    expect(find.text('You can spend'), findsOneWidget);
    expect(find.text(Money.format(s.dailyLimitCents)), findsWidgets);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text(Money.format(s.weeklyLimitCents)), findsWidgets);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text(Money.format(s.monthlyLimitCents)), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  // C3: chips are solid gold with dark text when picked.
  test('filter chip label turns dark on gold when selected', () {
    final color = buildAppTheme().chipTheme.labelStyle!.color! as WidgetStateColor;
    expect(color.resolve({WidgetState.selected}), AppColors.onPrimary);
    expect(color.resolve(<WidgetState>{}), AppColors.ink);
  });
}
