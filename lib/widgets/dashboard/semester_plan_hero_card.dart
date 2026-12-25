import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../models/semester_plan.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';

/// Main card at the top of Home (dark "D" style): left to spend in large
/// type, per day and days left, three progress rings (semester passed,
/// budget used, allowance used), spendable and projected savings.
/// Only used while the semester has not ended; the smaller
/// `SemesterOverviewCard` covers the empty and ended states.
class SemesterPlanHeroCard extends StatelessWidget {
  final SemesterPlan plan;
  final SemesterSummary summary;
  /// Opens the semester screen (null when already on it).
  final VoidCallback? onOpen;
  final VoidCallback onEdit;

  /// Savings expected by the end of the semester (null = hide).
  final int? projectedSavingsCents;

  /// This month's overall budget used, 0–100+ (null = no budget yet).
  final double? budgetUsedPercent;

  /// Current allowance used, 0–100+ (null = no allowance recorded).
  final double? allowanceUsedPercent;

  const SemesterPlanHeroCard({
    super.key,
    required this.plan,
    required this.summary,
    this.onOpen,
    required this.onEdit,
    this.projectedSavingsCents,
    this.budgetUsedPercent,
    this.allowanceUsedPercent,
  });

  /// "Day 23 of 120" style progress text (also used by tests).
  static String dayProgressText(SemesterSummary s, DateTime startDate, {DateTime? today}) {
    if (s.status == SemesterStatus.notStarted) {
      final days = AppDates.daysBetween(today ?? AppDates.today(), startDate);
      return days <= 1 ? S.current.startsTomorrow : S.current.startsInDays(days);
    }
    final day = (s.totalDays - s.daysRemaining + 1).clamp(1, s.totalDays);
    return S.current.dayOfTotal(day, s.totalDays);
  }

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final notStarted = s.status == SemesterStatus.notStarted;
    final overspent = s.remainingCents < 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onOpen,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: AppColors.primaryGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            border: Border.all(color: AppColors.gray300),
          ),
          child: Column(
            children: [
              // Header: plan name, day progress, edit
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white),
                        ),
                        Text(
                          '${dayProgressText(s, plan.startDate)} · '
                          '${AppDates.formatShort(plan.startDate)} – ${AppDates.format(plan.endDate)}',
                          style: const TextStyle(fontSize: 12, color: AppColors.heroMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onEdit,
                    tooltip: context.s.editPlan,
                    icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.heroMuted),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Left to spend, centred
              Text(
                overspent ? context.s.overspentThisSemester : context.s.leftToSpendThisSemester,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: overspent ? AppColors.red : AppColors.gold,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Money.format(s.remainingCents.abs()),
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: overspent ? AppColors.red : AppColors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 13, color: AppColors.heroMuted),
                  children: [
                    TextSpan(text: notStarted ? context.s.heroPlannedPrefix : context.s.heroSpendPrefix),
                    TextSpan(
                      text: Money.format(s.dailyLimitCents),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.white),
                    ),
                    TextSpan(text: context.s.heroADay),
                    TextSpan(
                      text: notStarted ? '${s.totalDays}' : '${s.daysRemaining}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.white),
                    ),
                    TextSpan(text: notStarted ? context.s.heroDaysInSemester : context.s.heroDaysLeft),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Three progress rings
              Row(
                children: [
                  Expanded(
                    child: _Ring(
                      percent: notStarted ? 0 : s.elapsedFraction * 100,
                      color: AppColors.purple,
                      label: context.s.ringSemesterPassed,
                    ),
                  ),
                  Expanded(
                    child: _Ring(percent: budgetUsedPercent, color: AppColors.teal, label: context.s.ringBudgetUsed),
                  ),
                  Expanded(
                    child: _Ring(percent: allowanceUsedPercent, color: AppColors.orange, label: context.s.ringAllowanceUsed),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Spendable for the semester
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(context.s.spendableForSemester,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heroMuted)),
                        ),
                        Text(
                          Money.format(s.spendableCents),
                          style: const TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(context.s.spentSoFar, style: const TextStyle(fontSize: 12.5, color: AppColors.heroMuted)),
                        ),
                        Text(Money.format(s.spentCents),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.white)),
                      ],
                    ),
                  ],
                ),
              ),
              if (projectedSavingsCents != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.savings_outlined, size: 17, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.s.projectedSavingsByEnd(
                            Money.format(projectedSavingsCents! < 0 ? 0 : projectedSavingsCents!, withDecimals: false)),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.goldLight),
                      ),
                    ),
                  ],
                ),
              ],
              if (onOpen != null) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(context.s.spendingByDayWeek,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gold)),
                    const Icon(Icons.chevron_right, size: 18, color: AppColors.gold),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A progress ring with the percentage in the middle and a label below.
/// [percent] null shows "–" (no data yet).
class _Ring extends StatelessWidget {
  final double? percent;
  final Color color;
  final String label;

  const _Ring({required this.percent, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = percent;
    final value = p == null ? 0.0 : (p / 100).clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        SizedBox(
          width: 78,
          height: 78,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 78,
                height: 78,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.gray200,
                  valueColor: AlwaysStoppedAnimation(p != null && p > 100 ? AppColors.red : color),
                ),
              ),
              Text(
                p == null ? '–' : '${p.round()}%',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AppColors.heroMuted)),
      ],
    );
  }
}
