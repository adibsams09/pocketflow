import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/budget_calculator.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/insights_calculator.dart';
import '../utils/money.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/dashboard/savings_target_card.dart';
import '../widgets/dashboard/semester_overview_card.dart';
import '../widgets/dashboard/semester_ring_hero.dart';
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

    Widget line(String label, int cents, {bool minus = false, bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: bold ? 14.5 : 13.5,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                    color: bold ? AppColors.ink : AppColors.gray700,
                  ),
                ),
              ),
              Text(
                '${minus && cents > 0 ? '−' : ''}${Money.format(cents)}',
                style: TextStyle(
                  fontSize: bold ? 17 : 14,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        );

    // "Left to spend" in a coloured box so it stands out.
    Widget leftToSpend(int cents) {
      final over = cents < 0;
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: over ? AppColors.redBg : AppColors.limeBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: over ? AppColors.red : AppColors.green400),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(over ? context.s.overspent : context.s.leftToSpend,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: over ? AppColors.red : AppColors.green800)),
            ),
            Text(Money.format(cents.abs()),
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w900, color: over ? AppColors.red : AppColors.green800)),
          ],
        ),
      );
    }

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
                      budgetUsedPercent: data == null ? null : overallBudgetPercent(data.budgetStatuses),
                      allowanceUsedPercent: data?.allowanceSummary?.usagePercent,
                    )
                  else
                    SemesterOverviewCard(
                      plan: plan,
                      summary: summary,
                      onCreate: () => push(const SemesterPlanFormScreen()),
                      onEdit: () => push(SemesterPlanFormScreen(existing: plan)),
                    ),
                  if (plan != null && data?.autoBudget != null) ...[
                    const SizedBox(height: 20),
                    SavingsTargetCard(
                      result: data!.autoBudget,
                      projection: data.savingsProjection,
                      onEdit: () => showSavingsTargetSheet(context, data.autoBudget!),
                    ),
                  ],
                  if (plan != null && summary != null) ...[
                    const SizedBox(height: 14),
                    DashboardCard(
                      title: context.s.yourPlan,
                      icon: Icons.account_balance_outlined,
                      actionLabel: context.s.edit,
                      onAction: () => push(SemesterPlanFormScreen(existing: plan)),
                      child: Column(
                        children: [
                          if (summary.allowanceFromRecord)
                            line(context.s.allowanceForSemester, summary.allowanceFundsCents)
                          else if (plan.allowanceCents > 0)
                            line(context.s.semesterAllowance, plan.allowanceCents),
                          if (plan.ptptnScholarshipCents > 0) line(context.s.ptptnSlashScholarship, plan.ptptnScholarshipCents),
                          if (summary.extraIncomeCents > 0) line(context.s.extraIncomeSoFar, summary.extraIncomeCents),
                          line(context.s.tuitionFees, plan.tuitionCents, minus: true),
                          line(context.s.accommodationShort, plan.accommodationCents, minus: true),
                          if (plan.monthlyBillsCents > 0)
                            line(context.s.monthlyBillsTimes(Money.format(plan.monthlyBillsCents)),
                                plan.billsForSemesterCents,
                                minus: true),
                          if (plan.otherCommitmentsCents > 0)
                            line(context.s.otherCommitments, plan.otherCommitmentsCents, minus: true),
                          if (plan.emergencySavingsCents > 0)
                            line(context.s.emergencySavings, plan.emergencySavingsCents, minus: true),
                          const Divider(height: 18),
                          line(context.s.spendableForSemester, summary.spendableCents, bold: true),
                          line(context.s.spentSoFar, summary.spentCents, minus: true),
                          leftToSpend(summary.remainingCents),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SemesterSpendingCard(
                      plan: plan,
                      transactions: data?.periodTransactions ?? const [],
                      plannedDailyCents: summary.plannedDailyCents,
                    ),
                    const SizedBox(height: 14),
                    DashboardCard(
                      title: context.s.spendingByMonth,
                      icon: Icons.calendar_view_month_outlined,
                      child: months.isEmpty
                          ? Text(context.s.noMonthsYet,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                          : Column(
                              children: [
                                for (final m in months)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(AppDates.formatMonth(m.month),
                                              style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
                                        ),
                                        Text(Money.format(m.expenseCents),
                                            style: const TextStyle(
                                                fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                  if (plan != null && plan.id != null) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _delete(context, plan.id!, plan.name),
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
                        label: Text(context.s.deleteSemesterPlan,
                            style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                      ),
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
