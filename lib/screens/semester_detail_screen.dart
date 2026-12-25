import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/insights_calculator.dart';
import '../utils/money.dart';
import '../widgets/dashboard/savings_target_card.dart';
import '../widgets/dashboard/semester_overview_card.dart';
import '../widgets/dashboard/semester_ring_hero.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import '../widgets/semester_spending_card.dart';
import 'savings_target_sheet.dart';
import 'semester_plan_form_screen.dart';

/// The semester plan on a full screen: the plan, spending by day/week and month.
class SemesterDetailScreen extends StatelessWidget {
  const SemesterDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final plan = data?.semesterPlan;
    final summary = data?.semesterSummary;
    void push(Widget s) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => s));

    final today = AppDates.today();
    final until = plan == null ? today : (today.isAfter(plan.endDate) ? plan.endDate : today);
    final months = plan == null || today.isBefore(plan.startDate)
        ? const <MonthTotal>[]
        : monthlyTrend(data!.periodTransactions, plan.startDate, until);

    final monthMax = months.fold<int>(0, (m, t) => t.expenseCents > m ? t.expenseCents : m);

    // Costs are shown with a minus sign.
    Widget cost(String label, int cents) => LineItem(label, '${cents > 0 ? '−' : ''}${Money.format(cents)}');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.semesterWord, large: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  // Design A: the same big ring as Home.
                  if (plan != null && summary != null && summary.status != SemesterStatus.ended)
                    SemesterRingHero(
                      plan: plan,
                      summary: summary,
                      onEdit: () => push(SemesterPlanFormScreen(existing: plan)),
                    )
                  else
                    SemesterOverviewCard(
                      plan: plan,
                      summary: summary,
                      onCreate: () => push(const SemesterPlanFormScreen()),
                      onEdit: () => push(SemesterPlanFormScreen(existing: plan)),
                    ),
                  if (plan != null && summary != null) ...[
                    const SizedBox(height: 18),
                    SemesterSpendingCard(
                      plan: plan,
                      transactions: data?.periodTransactions ?? const [],
                      plannedDailyCents: summary.plannedDailyCents,
                    ),
                    const SizedBox(height: 18),
                    SectionCard(
                      title: context.s.yourPlan,
                      actionLabel: context.s.edit,
                      onAction: () => push(SemesterPlanFormScreen(existing: plan)),
                      child: Column(
                        children: [
                          // Money coming in
                          if (summary.allowanceFromRecord)
                            LineItem(context.s.allowanceForSemester, Money.format(summary.allowanceFundsCents))
                          else if (plan.allowanceCents > 0)
                            LineItem(context.s.semesterAllowance, Money.format(plan.allowanceCents)),
                          if (plan.ptptnScholarshipCents > 0)
                            LineItem(context.s.ptptnSlashScholarship, Money.format(plan.ptptnScholarshipCents)),
                          if (summary.extraIncomeCents > 0)
                            LineItem(context.s.extraIncomeSoFar, Money.format(summary.extraIncomeCents)),
                          const Divider(height: 22),
                          // Fixed costs
                          cost(context.s.tuitionFees, plan.tuitionCents),
                          cost(context.s.accommodationShort, plan.accommodationCents),
                          if (plan.monthlyBillsCents > 0)
                            cost(context.s.monthlyBillsTimes(Money.format(plan.monthlyBillsCents)),
                                plan.billsForSemesterCents),
                          if (plan.otherCommitmentsCents > 0)
                            cost(context.s.otherCommitments, plan.otherCommitmentsCents),
                          if (plan.emergencySavingsCents > 0)
                            cost(context.s.emergencySavings, plan.emergencySavingsCents),
                          const Divider(height: 22),
                          LineItem(context.s.spendableForSemester, Money.format(summary.spendableCents), strong: true),
                          cost(context.s.spentSoFar, summary.spentCents),
                          LineItem(
                            summary.remainingCents < 0 ? context.s.overspent : context.s.leftToSpend,
                            Money.format(summary.remainingCents.abs()),
                            strong: true,
                            valueColor: summary.remainingCents < 0 ? AppColors.red : AppColors.gold,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (plan != null && data?.autoBudget != null) ...[
                    const SizedBox(height: 18),
                    SavingsTargetCard(
                      result: data!.autoBudget,
                      projection: data.savingsProjection,
                      onEdit: () => showSavingsTargetSheet(context, data.autoBudget!),
                    ),
                  ],
                  if (plan != null && summary != null) ...[
                    const SizedBox(height: 18),
                    SectionCard(
                      title: context.s.spendingByMonth,
                      child: months.isEmpty
                          ? Text(context.s.noMonthsYet, style: mutedText)
                          : Column(
                              children: [
                                for (final m in months)
                                  BarRow(
                                    label: AppDates.formatMonth(m.month),
                                    amount: Money.format(m.expenseCents),
                                    value: monthMax == 0 ? 0 : m.expenseCents / monthMax,
                                  ),
                              ],
                            ),
                    ),
                  ],
                  if (plan != null && plan.id != null) ...[
                    const SizedBox(height: 18),
                    DangerTextButton(
                      label: context.s.deleteSemesterPlan,
                      onPressed: () => _delete(context, plan.id!, plan.name),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, String id, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: context.s.deleteNamedPlainQ(name),
      message: context.s.planWillBeRemoved,
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<DashboardProvider>().deleteSemesterPlan(id);
      showAppSnackBarOn(messenger, S.current.semesterPlanDeleted);
      navigator.pop();
    } catch (e) {
      showAppSnackBarOn(messenger, friendlyErrorMessage(e), isError: true);
    }
  }
}
