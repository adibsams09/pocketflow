import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/projection.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';

/// Student Survival Mode in detail: where spending is heading, essentials
/// vs non-essentials, and rule-based suggestions.
class SurvivalDetailScreen extends StatelessWidget {
  const SurvivalDetailScreen({super.key});

  static (String, Color, IconData) _levelStyle(SurvivalLevel level) {
    switch (level) {
      case SurvivalLevel.healthy:
        return (S.current.onTrack, AppColors.green700, Icons.check_circle_outline);
      case SurvivalLevel.caution:
        return (S.current.spendingABitFast, AppColors.amber, Icons.speed_outlined);
      case SurvivalLevel.survival:
        return (S.current.survivalMode, const Color(0xFFFF8A5C), Icons.warning_amber_rounded);
      case SurvivalLevel.critical:
        return (S.current.budgetUsedUp, AppColors.red, Icons.error_outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final survival = data?.survival;
    final source = data?.survivalSource;

    Widget body;
    if (data == null || survival == null || source == null) {
      body = DashboardCard(
        title: context.s.survivalMode,
        icon: Icons.shield_outlined,
        child: EmptyStateContent(
          icon: Icons.account_balance_wallet_outlined,
          title: context.s.nothingToCheck,
          message: context.s.survivalNeedsSetup,
        ),
      );
    } else {
      final today = AppDates.today();
      late DateTime from;
      late DateTime end;
      late int spent;
      late String periodLabel;
      if (source == SurvivalSource.allowance) {
        final a = data.allowance!;
        final s = data.allowanceSummary!;
        from = a.receivedDate;
        end = a.nextAllowanceDate;
        spent = s.spentCents;
        periodLabel = context.s.untilNextAllowanceOn(AppDates.format(end));
      } else {
        final p = data.semesterPlan!;
        final s = data.semesterSummary!;
        from = p.startDate;
        end = p.endDate;
        spent = s.spentCents;
        periodLabel = context.s.untilSemesterEndsOn(AppDates.format(end));
      }

      final daysElapsed = AppDates.daysBetween(from, today) + 1;
      final projection = projectSpending(
        spentCents: spent,
        remainingCents: survival.remainingCents,
        daysElapsed: daysElapsed,
        daysRemaining: survival.daysRemaining,
        today: today,
      );
      final essentials = splitEssentials(data.periodTransactions, from, today);
      final cuts = suggestCuts(
        transactions: data.periodTransactions,
        from: from,
        to: today,
        shortfallCents: projection.shortfallCents,
      );
      final (label, color, icon) = _levelStyle(survival.level);

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Status ----
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withAlpha(90), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 22),
                    const SizedBox(width: 8),
                    Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.s.basedOnPeriod(source == SurvivalSource.allowance, periodLabel),
                  style: const TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.35),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatItem(
                        label: survival.remainingCents < 0 ? context.s.overspent : context.s.moneyLeft,
                        value: Money.format(survival.remainingCents.abs()),
                        valueColor: survival.remainingCents < 0 ? AppColors.red : AppColors.ink,
                      ),
                    ),
                    Expanded(
                      child: StatItem(
                        label: context.s.safePerDayNow,
                        value: Money.format(survival.dailyLimitCents),
                        valueColor: AppColors.green700,
                      ),
                    ),
                    Expanded(child: StatItem(label: context.s.plannedPerDay, value: Money.format(survival.plannedDailyCents))),
                  ],
                ),
                const SizedBox(height: 8),
                Text(context.s.daysLeftCount(survival.daysRemaining),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- Projection ----
          DashboardCard(
            title: context.s.whereSpendingHeading,
            icon: Icons.trending_up,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: StatItem(label: context.s.averagePerDayLabel, value: Money.format(projection.averageDailyCents))),
                    Expanded(
                        child: StatItem(
                            label: context.s.projectedSpend, value: Money.format(projection.projectedSpendCents))),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: projection.willRunOut ? AppColors.redBg : AppColors.limeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    projection.averageDailyCents == 0 && !projection.willRunOut
                        ? context.s.noSpendingThisPeriod
                        : projection.willRunOut
                            ? (projection.runOutDate == today
                                ? context.s.noMoneyForNextDays(projection.shortDays)
                                : context.s.runsOutOn(AppDates.format(projection.runOutDate!), projection.shortDays,
                                    Money.format(projection.shortfallCents)))
                            : context.s.moneyWillLast,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: projection.willRunOut ? const Color(0xFFFFB4B4) : AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- Essentials ----
          DashboardCard(
            title: context.s.needsVsWants,
            icon: Icons.balance_outlined,
            child: essentials.totalCents == 0
                ? Text(context.s.noExpensesThisPeriod,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 12,
                          child: Row(
                            children: [
                              // Only parts with spending are drawn (flex must be > 0).
                              if (essentials.essentialCents > 0)
                                Expanded(
                                  flex: essentials.essentialCents,
                                  child: Container(color: AppColors.green600),
                                ),
                              if (essentials.nonEssentialCents > 0)
                                Expanded(
                                  flex: essentials.nonEssentialCents,
                                  child: Container(color: AppColors.amber),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _Legend(
                        color: AppColors.green600,
                        label: context.s.needsLabel,
                        value: '${Money.format(essentials.essentialCents)} · ${essentials.essentialPercent.round()}%',
                      ),
                      _Legend(
                        color: AppColors.amber,
                        label: context.s.wantsLabel,
                        value:
                            '${Money.format(essentials.nonEssentialCents)} · ${essentials.nonEssentialPercent.round()}%',
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),

          // ---- Suggestions ----
          DashboardCard(
            title: context.s.whatYouCanDo,
            icon: Icons.lightbulb_outline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cuts.isNotEmpty) ...[
                  Text(context.s.spendLessOnWants,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
                  const SizedBox(height: 6),
                  for (final c in cuts)
                    _Tip(context.s.cutAbout(c.categoryName, Money.format(c.cutCents), Money.format(c.spentCents))),
                ],
                if (projection.willRunOut && cuts.isEmpty)
                  _Tip(context.s.mostlyNeeds),
                _Tip(context.s.payNeedsFirst),
                _Tip(context.s.keepEachDayUnder(Money.format(survival.dailyLimitCents))),
                _Tip(context.s.recordEveryExpense),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.s.guidanceOnly,
            style: const TextStyle(fontSize: 11, color: AppColors.gray500, height: 1.4),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.survivalMode),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  const _Legend({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.gray700))),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ],
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  final String text;
  const _Tip(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ', style: TextStyle(fontSize: 12.5, color: AppColors.green700)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4))),
        ],
      ),
    );
  }
}
