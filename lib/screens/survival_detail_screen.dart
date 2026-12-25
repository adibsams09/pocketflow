import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/projection.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

/// Student Survival Mode in detail: where spending is heading, essentials
/// vs non-essentials, and rule-based suggestions.
class SurvivalDetailScreen extends StatelessWidget {
  const SurvivalDetailScreen({super.key});

  static (String, Color, IconData) _levelStyle(SurvivalLevel level) {
    switch (level) {
      case SurvivalLevel.healthy:
        return (S.current.onTrack, AppColors.teal, Icons.check_circle_outline);
      case SurvivalLevel.caution:
        return (S.current.spendingABitFast, AppColors.orange, Icons.speed_outlined);
      case SurvivalLevel.survival:
        return (S.current.survivalMode, AppColors.orange, Icons.warning_amber_rounded);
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
      body = EmptyPage(
        icon: Icons.shield_outlined,
        title: context.s.nothingToCheck,
        message: context.s.survivalNeedsSetup,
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
      final overspent = survival.remainingCents < 0;
      final nothingSpent = projection.averageDailyCents == 0 && !projection.willRunOut;

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Status: what is safe to spend per day (or how much over) ----
          _StatusCard(
            level: survival.level,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(label,
                          style: TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: color)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Figure(
                  label: overspent ? context.s.overspent : context.s.safePerDayNow,
                  value: Money.format(overspent ? survival.remainingCents.abs() : survival.dailyLimitCents),
                  size: AppText.figure,
                  color: overspent ? AppColors.red : AppColors.ink,
                ),
                const SizedBox(height: 6),
                Text(context.s.basedOnPeriod(source == SurvivalSource.allowance, periodLabel), style: mutedText),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---- Projection ----
          NoteBox(
            nothingSpent
                ? context.s.noSpendingThisPeriod
                : projection.willRunOut
                    ? (projection.runOutDate == today
                        ? context.s.noMoneyForNextDays(projection.shortDays)
                        : context.s.runsOutOn(AppDates.format(projection.runOutDate!), projection.shortDays,
                            Money.format(projection.shortfallCents)))
                    : context.s.moneyWillLast,
            kind: nothingSpent
                ? NoteKind.info
                : !projection.willRunOut
                    ? NoteKind.good
                    : (survival.level == SurvivalLevel.critical ? NoteKind.error : NoteKind.warning),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: context.s.whereSpendingHeading,
            child: Column(
              children: [
                if (overspent)
                  LineItem(context.s.safePerDayNow, Money.format(survival.dailyLimitCents))
                else
                  LineItem(context.s.moneyLeft, Money.format(survival.remainingCents)),
                LineItem(context.s.periodLeft, context.s.daysLeftCount(survival.daysRemaining)),
                LineItem(context.s.plannedPerDay, Money.format(survival.plannedDailyCents)),
                LineItem(
                  context.s.averagePerDayLabel,
                  Money.format(projection.averageDailyCents),
                  valueColor:
                      projection.averageDailyCents > survival.plannedDailyCents ? AppColors.orange : AppColors.ink,
                ),
                LineItem(context.s.projectedSpend, Money.format(projection.projectedSpendCents)),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ---- Essentials ----
          SectionCard(
            title: context.s.needsVsWants,
            child: essentials.totalCents == 0
                ? Text(context.s.noExpensesThisPeriod, style: mutedText)
                : SplitBar(
                    needsCents: essentials.essentialCents,
                    wantsCents: essentials.nonEssentialCents,
                    needsText:
                        '${context.s.needsLabel}: ${Money.format(essentials.essentialCents)} · ${essentials.essentialPercent.round()}%',
                    wantsText:
                        '${context.s.wantsLabel}: ${Money.format(essentials.nonEssentialCents)} · ${essentials.nonEssentialPercent.round()}%',
                  ),
          ),
          const SizedBox(height: 24),

          // ---- Suggestions ----
          SectionTitle(context.s.whatYouCanDo),
          const SizedBox(height: 8),
          if (cuts.isNotEmpty) ...[
            Text(context.s.spendLessOnWants, style: mutedText),
            const SizedBox(height: 4),
            for (final c in cuts)
              _Tip(Icons.content_cut,
                  context.s.cutAbout(c.categoryName, Money.format(c.cutCents), Money.format(c.spentCents))),
          ],
          if (projection.willRunOut && cuts.isEmpty) _Tip(Icons.restaurant_outlined, context.s.mostlyNeeds),
          _Tip(Icons.priority_high_rounded, context.s.payNeedsFirst),
          if (survival.dailyLimitCents > 0)
            _Tip(Icons.today_outlined, context.s.keepEachDayUnder(Money.format(survival.dailyLimitCents))),
          _Tip(Icons.edit_note_outlined, context.s.recordEveryExpense),
          const SizedBox(height: 14),
          Text(context.s.guidanceOnly, style: mutedText.copyWith(fontSize: AppText.tiny)),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.survivalMode, large: true),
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

/// Glowing card when all is well; tinted orange or red when it is not.
class _StatusCard extends StatelessWidget {
  final SurvivalLevel level;
  final Widget child;
  const _StatusCard({required this.level, required this.child});

  @override
  Widget build(BuildContext context) {
    if (level == SurvivalLevel.healthy) return GlowCard(child: child);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: level == SurvivalLevel.critical ? AppColors.redBg : AppColors.amberBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }
}

class _Tip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Tip(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          RoundIcon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Text(keepAmounts(text), style: const TextStyle(fontSize: AppText.body, color: AppColors.ink, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
