import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/semester_plan.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import 'semester_plan_hero_card.dart';

/// Home hero in design "A" (approved 25/12/2026): one big ring showing how
/// much of the semester's spendable money is left, a limit chip that the
/// Day / Week / Month buttons switch, and three small rings (semester
/// passed, budget used, allowance used). Same data as
/// [SemesterPlanHeroCard]; only the layout differs.
class SemesterRingHero extends StatefulWidget {
  final SemesterPlan plan;
  final SemesterSummary summary;
  final VoidCallback? onOpen;
  final VoidCallback onEdit;

  /// This month's overall budget used, 0–100+ (null = no budget yet).
  final double? budgetUsedPercent;

  /// Current allowance used, 0–100+ (null = no allowance recorded).
  final double? allowanceUsedPercent;

  const SemesterRingHero({
    super.key,
    required this.plan,
    required this.summary,
    this.onOpen,
    required this.onEdit,
    this.budgetUsedPercent,
    this.allowanceUsedPercent,
  });

  /// Share of the spendable money still left, 0–1 (0 when overspent).
  static double leftFraction(SemesterSummary s) {
    if (s.spendableCents <= 0) return 0;
    return (s.remainingCents / s.spendableCents).clamp(0.0, 1.0).toDouble();
  }

  @override
  State<SemesterRingHero> createState() => _SemesterRingHeroState();
}

class _SemesterRingHeroState extends State<SemesterRingHero> {
  int _period = 0; // 0 day, 1 week, 2 month

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final notStarted = s.status == SemesterStatus.notStarted;
    final overspent = s.remainingCents < 0;
    final limit = [s.dailyLimitCents, s.weeklyLimitCents, s.monthlyLimitCents][_period];

    return Column(
      children: [
        // Plan name and day progress, with edit
        Row(
          children: [
            Expanded(
              child: Text(
                '${widget.plan.name} · ${AppDates.formatShort(widget.plan.startDate)} – ${AppDates.format(widget.plan.endDate)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gold),
              ),
            ),
            IconButton(
              onPressed: widget.onEdit,
              tooltip: context.s.editPlan,
              icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.gray600),
            ),
          ],
        ),

        // The big ring (tap: semester screen)
        Semantics(
          button: widget.onOpen != null,
          label: '${overspent ? context.s.overspentShort : context.s.leftThisSemesterShort} '
              '${Money.format(s.remainingCents.abs())}',
          child: InkWell(
            onTap: widget.onOpen,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: overspent ? 1 : SemesterRingHero.leftFraction(s),
                      strokeWidth: 16,
                      strokeCap: StrokeCap.round,
                      backgroundColor: AppColors.gray200,
                      valueColor: AlwaysStoppedAnimation(overspent ? AppColors.red : AppColors.gold),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          overspent ? context.s.overspentShort : context.s.leftThisSemesterShort,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: overspent ? AppColors.red : AppColors.gray600),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            Money.format(s.remainingCents.abs()),
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: overspent ? AppColors.red : AppColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          notStarted
                              ? SemesterPlanHeroCard.dayProgressText(s, widget.plan.startDate)
                              : context.s.daysLeftCount(s.daysRemaining),
                          style: const TextStyle(fontSize: 13, color: AppColors.gray600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Limit chip, switched by Day / Week / Month
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: AppColors.green100, borderRadius: BorderRadius.circular(999)),
          child: Text(
            context.s.spendPerPeriod(Money.format(limit), _period, planned: notStarted),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.gold),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(context.s.periodDay)),
              ButtonSegment(value: 1, label: Text(context.s.periodWeek)),
              ButtonSegment(value: 2, label: Text(context.s.periodMonth)),
            ],
            selected: {_period},
            onSelectionChanged: (v) => setState(() => _period = v.first),
            showSelectedIcon: true,
          ),
        ),
        const SizedBox(height: 14),

        // Three small rings
        Row(
          children: [
            Expanded(
              child: _MiniRing(
                percent: notStarted ? 0 : s.elapsedFraction * 100,
                color: AppColors.purple,
                label: context.s.ringSemesterPassed,
              ),
            ),
            Expanded(
              child: _MiniRing(percent: widget.budgetUsedPercent, color: AppColors.teal, label: context.s.ringBudgetUsed),
            ),
            Expanded(
              child: _MiniRing(
                  percent: widget.allowanceUsedPercent, color: AppColors.orange, label: context.s.ringAllowanceUsed),
            ),
          ],
        ),
      ],
    );
  }
}

/// A small ring with its percentage inside and a label beside it.
/// [percent] null shows "–" (no data yet).
class _MiniRing extends StatelessWidget {
  final double? percent;
  final Color color;
  final String label;

  const _MiniRing({required this.percent, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = percent;
    final value = p == null ? 0.0 : (p / 100).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.gray200,
                  valueColor: AlwaysStoppedAnimation(p != null && p > 100 ? AppColors.red : color),
                ),
              ),
              Text(
                p == null ? '–' : '${p.round()}%',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.white),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, height: 1.2, color: AppColors.gray600),
          ),
        ),
      ],
    );
  }
}
