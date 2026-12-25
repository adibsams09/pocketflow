import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/semester_plan.dart';
import 'package:mybudget_flutter/theme/app_colors.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/budget_calculator.dart';
import 'package:mybudget_flutter/utils/finance_calculator.dart';
import 'package:mybudget_flutter/widgets/dashboard/semester_plan_hero_card.dart';

// 21/12/2026: dark "D" theme and the Home hero card with three rings.

void main() {
  final plan = SemesterPlan(
    name: 'Sem 7',
    startDate: DateTime(2026, 12, 3),
    endDate: DateTime(2027, 4, 1),
    tuitionCents: 0,
    accommodationCents: 0,
  );

  Future<void> pumpHero(WidgetTester tester, {double? budget, double? allowance}) async {
    final summary = calculateSemester(plan: plan, transactions: const [], today: DateTime(2026, 12, 21));
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: SemesterPlanHeroCard(
            plan: plan,
            summary: summary,
            onEdit: () {},
            budgetUsedPercent: budget,
            allowanceUsedPercent: allowance,
          ),
        ),
      ),
    ));
  }

  testWidgets('hero card shows the three rings with their percentages', (tester) async {
    await pumpHero(tester, budget: 62.4, allowance: 41);
    expect(find.text('Semester passed'), findsOneWidget);
    expect(find.text('Budget used'), findsOneWidget);
    expect(find.text('Allowance used'), findsOneWidget);
    expect(find.text('62%'), findsOneWidget);
    expect(find.text('41%'), findsOneWidget);
    expect(find.text('Spendable for the semester'), findsOneWidget);
  });

  testWidgets('a ring without data shows a dash', (tester) async {
    await pumpHero(tester);
    expect(find.text('–'), findsNWidgets(2));
  });

  test('theme is dark with the gold accent', () {
    final t = buildAppTheme();
    expect(t.brightness, Brightness.dark);
    expect(t.colorScheme.primary, AppColors.gold);
    expect(t.scaffoldBackgroundColor, AppColors.background);
  });

  test('overall budget percent ignores category budgets', () {
    expect(overallBudgetPercent(const []), isNull);
  });
}
