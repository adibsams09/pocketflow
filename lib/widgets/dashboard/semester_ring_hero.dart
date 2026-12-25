import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/semester_plan.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import '../design_a.dart';
import 'semester_plan_hero_card.dart';

/// Home hero, refined design C1 (approved 25/12/2026): a double ring, thick =
/// share of the semester's money left, thin teal = share of the semester
/// left. If the thick ring is the shorter one, money is running out faster
/// than time. Below it one "You can spend" panel for a day, week or month.
class SemesterRingHero extends StatefulWidget {
  final SemesterPlan plan;
  final SemesterSummary summary;
  final VoidCallback? onOpen;

  /// Shows the plan's name, dates and an edit button above the ring.
  final VoidCallback? onEdit;

  /// Shown between the ring and the spending panel (a spending warning).
  final Widget? notice;

  const SemesterRingHero({
    super.key,
    required this.plan,
    required this.summary,
    this.onOpen,
    this.onEdit,
    this.notice,
  });

  /// Share of the spendable money still left, 0–1 (0 when overspent).
  static double leftFraction(SemesterSummary s) {
    if (s.spendableCents <= 0) return 0;
    return (s.remainingCents / s.spendableCents).clamp(0.0, 1.0).toDouble();
  }

  /// Share of the semester's days still left, 0–1 (1 before it starts).
  static double timeLeftFraction(SemesterSummary s) {
    if (s.status == SemesterStatus.notStarted) return 1;
    return (1 - s.elapsedFraction).clamp(0.0, 1.0).toDouble();
  }

  /// Red when overspent, orange when spending is ahead of the plan (same
  /// rule as the spending warnings), otherwise gold.
  static Color moneyColor(SemesterSummary s) {
    if (s.remainingCents < 0) return AppColors.red;
    if (s.status == SemesterStatus.notStarted) return AppColors.gold;
    final a = assessSurvival(
      remainingCents: s.remainingCents,
      dailyLimitCents: s.dailyLimitCents,
      plannedDailyCents: s.plannedDailyCents,
      daysRemaining: s.daysRemaining,
    );
    return a.showBanner ? AppColors.orange : AppColors.gold;
  }

  @override
  State<SemesterRingHero> createState() => _SemesterRingHeroState();
}

class _SemesterRingHeroState extends State<SemesterRingHero> {
  int _period = 0; // 0 day, 1 week, 2 month

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final t = context.s;
    final notStarted = s.status == SemesterStatus.notStarted;
    final overspent = s.remainingCents < 0;
    final limit = [s.dailyLimitCents, s.weeklyLimitCents, s.monthlyLimitCents][_period];
    final money = SemesterRingHero.leftFraction(s);
    final time = SemesterRingHero.timeLeftFraction(s);
    final moneyColor = SemesterRingHero.moneyColor(s);
    final moneyText = t.moneyLeftPercent((money * 100).round());
    final timeText = t.timeLeftPercent((time * 100).round());
    final heading = overspent ? t.overspentShort : t.leftThisSemesterShort;
    final amount = Money.format(s.remainingCents.abs());
    final days = notStarted
        ? SemesterPlanHeroCard.dayProgressText(s, widget.plan.startDate)
        : t.daysLeftCount(s.daysRemaining);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onEdit != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.plan.name} · ${AppDates.formatShort(widget.plan.startDate)} – ${AppDates.format(widget.plan.endDate)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600),
                ),
              ),
              IconButton(
                onPressed: widget.onEdit,
                tooltip: t.editPlan,
                icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.gray600),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],

        // The double ring (tap: semester screen)
        Center(
          child: Semantics(
            button: widget.onOpen != null,
            label: '$heading $amount. $days. $moneyText, $timeText',
            excludeSemantics: true,
            onTap: widget.onOpen,
            child: InkWell(
              onTap: widget.onOpen,
              customBorder: const CircleBorder(),
              child: DoubleRing(
                outer: overspent ? 1 : money,
                inner: time,
                outerColor: moneyColor,
                child: RingFigure(
                  label: heading,
                  figure: amount,
                  footer: days,
                  color: overspent ? AppColors.red : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        ExcludeSemantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 6,
            children: [
              _Legend(color: moneyColor, text: moneyText),
              _Legend(color: AppColors.teal, text: timeText),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (widget.notice != null) ...[widget.notice!, const SizedBox(height: 16)],

        // How much may be spent, for the chosen period
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(notStarted ? t.plannedToSpend : t.canSpend,
                        style: const TextStyle(fontSize: AppText.body, color: AppColors.ink)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        Money.format(limit),
                        style: const TextStyle(
                          fontSize: AppText.title,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentTrack(
                labels: [t.periodDay, t.periodWeek, t.periodMonth],
                selected: _period,
                onChanged: (v) => setState(() => _period = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(text, style: const TextStyle(fontSize: AppText.small, color: AppColors.ink)),
      ],
    );
  }
}
