import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
        return ('On track', AppColors.green700, Icons.check_circle_outline);
      case SurvivalLevel.caution:
        return ('Spending a bit fast', AppColors.amber, Icons.speed_outlined);
      case SurvivalLevel.survival:
        return ('Survival Mode', const Color(0xFFB2541B), Icons.warning_amber_rounded);
      case SurvivalLevel.critical:
        return ('Budget used up', AppColors.red, Icons.error_outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DashboardProvider>().data;
    final survival = data?.survival;
    final source = data?.survivalSource;

    Widget body;
    if (data == null || survival == null || source == null) {
      body = const DashboardCard(
        title: 'Survival Mode',
        icon: Icons.shield_outlined,
        child: EmptyStateContent(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Nothing to check yet',
          message: 'Set up your current allowance or an ongoing semester plan on Home to use Survival Mode.',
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
        periodLabel = 'until your next allowance on ${AppDates.format(end)}';
      } else {
        final p = data.semesterPlan!;
        final s = data.semesterSummary!;
        from = p.startDate;
        end = p.endDate;
        spent = s.spentCents;
        periodLabel = 'until the semester ends on ${AppDates.format(end)}';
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
              color: AppColors.white,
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
                  'Based on your ${source == SurvivalSource.allowance ? 'allowance' : 'semester plan'}, $periodLabel.',
                  style: const TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.35),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatItem(
                        label: survival.remainingCents < 0 ? 'Overspent' : 'Money left',
                        value: Money.format(survival.remainingCents.abs()),
                        valueColor: survival.remainingCents < 0 ? AppColors.red : AppColors.ink,
                      ),
                    ),
                    Expanded(
                      child: StatItem(
                        label: 'Safe per day now',
                        value: Money.format(survival.dailyLimitCents),
                        valueColor: AppColors.green700,
                      ),
                    ),
                    Expanded(child: StatItem(label: 'Planned per day', value: Money.format(survival.plannedDailyCents))),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${survival.daysRemaining} ${survival.daysRemaining == 1 ? 'day' : 'days'} left',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- Projection ----
          DashboardCard(
            title: 'Where your spending is heading',
            icon: Icons.trending_up,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: StatItem(label: 'Average per day', value: Money.format(projection.averageDailyCents))),
                    Expanded(
                        child: StatItem(
                            label: 'Projected spend', value: Money.format(projection.projectedSpendCents))),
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
                        ? 'No spending recorded yet in this period.'
                        : projection.willRunOut
                            ? (projection.runOutDate == today
                                ? 'You have no money left for the next ${projection.shortDays} days.'
                                : 'At your current pace your money runs out on '
                                    '${AppDates.format(projection.runOutDate!)}, ${projection.shortDays} '
                                    '${projection.shortDays == 1 ? 'day' : 'days'} early. You would need about '
                                    '${Money.format(projection.shortfallCents)} more.')
                            : 'At your current pace your money will last. Keep it up!',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: projection.willRunOut ? const Color(0xFF8A2C2A) : AppColors.green900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- Essentials ----
          DashboardCard(
            title: 'Needs vs wants',
            icon: Icons.balance_outlined,
            child: essentials.totalCents == 0
                ? const Text('No expenses in this period yet.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.gray600))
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
                        label: 'Needs (food, rent, transport, studies)',
                        value: '${Money.format(essentials.essentialCents)} · ${essentials.essentialPercent.round()}%',
                      ),
                      _Legend(
                        color: AppColors.amber,
                        label: 'Wants (entertainment, travel, others)',
                        value:
                            '${Money.format(essentials.nonEssentialCents)} · ${essentials.nonEssentialPercent.round()}%',
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),

          // ---- Suggestions ----
          DashboardCard(
            title: 'What you can do',
            icon: Icons.lightbulb_outline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cuts.isNotEmpty) ...[
                  const Text('Spend less on these wants for the rest of the period:',
                      style: TextStyle(fontSize: 12.5, color: AppColors.gray700)),
                  const SizedBox(height: 6),
                  for (final c in cuts)
                    _Tip('${c.categoryName}: cut about ${Money.format(c.cutCents)} '
                        '(you spent ${Money.format(c.spentCents)} so far).'),
                ],
                if (projection.willRunOut && cuts.isEmpty)
                  const _Tip('Most of your spending is on needs. Look for cheaper meals or shared transport.'),
                const _Tip('Pay for needs first: food, accommodation and transport.'),
                _Tip('Try to keep each day under ${Money.format(survival.dailyLimitCents)}.'),
                const _Tip('Record every expense so these numbers stay accurate.'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Guidance only, calculated from your own records with simple rules. It is not a guarantee of any financial outcome.',
            style: TextStyle(fontSize: 11, color: AppColors.gray500, height: 1.4),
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
            const ScreenHeader('Survival Mode'),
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
