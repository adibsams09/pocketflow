import 'package:flutter/material.dart';

import '../../constants/student_options.dart';
import '../../l10n/app_strings.dart';
import '../../models/allowance_period.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import '../design_a.dart';
import '../form_fields.dart';
import 'dashboard_card.dart';

/// Student Allowance Tracker: what is left of the current allowance and how
/// much is safe to spend each day.
class AllowanceTrackerCard extends StatelessWidget {
  final AllowancePeriod? allowance;
  final AllowanceSummary? summary;

  /// The semester overview. When its daily limit is lower, that limit is
  /// shown, so this card always agrees with Home.
  final SemesterSummary? semester;
  final VoidCallback onSetUp;
  final VoidCallback onRecordNew;

  /// Opens the Survival Mode detail screen (null hides the link).
  final VoidCallback? onDetails;

  const AllowanceTrackerCard({
    super.key,
    required this.allowance,
    required this.summary,
    required this.onSetUp,
    required this.onRecordNew,
    this.semester,
    this.onDetails,
  });

  static Color usageColor(double percent) {
    if (percent >= 90) return AppColors.red;
    if (percent >= 70) return AppColors.orange;
    return AppColors.gold;
  }

  @override
  Widget build(BuildContext context) {
    final a = allowance;
    final s = summary;
    return GlowCard(child: a == null || s == null ? _empty(context) : _content(context, a, s));
  }

  Widget _empty(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(context.s.howLongAllowance),
        const SizedBox(height: 6),
        Text(context.s.recordAllowanceHint, style: mutedText),
        const SizedBox(height: 16),
        PrimaryButton(label: context.s.setUpAllowance, onPressed: onSetUp),
      ],
    );
  }

  Widget _content(BuildContext context, AllowancePeriod a, AllowanceSummary s) {
    final overspent = s.remainingCents < 0;
    final setAside = s.commitmentsCents + s.reservedSavingsCents;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Figure(
          label: overspent ? context.s.overspentBy : context.s.allowanceLeft,
          value: Money.format(s.remainingCents.abs()),
          size: AppText.figure,
          color: overspent ? AppColors.red : AppColors.ink,
        ),
        const SizedBox(height: 4),
        Text(
          '${financialSourceFor(a.source).label} · '
          '${AppDates.formatShort(a.receivedDate)} – ${AppDates.format(a.nextAllowanceDate)}',
          style: mutedText,
        ),
        const SizedBox(height: 14),
        RoundedProgressBar(value: s.usagePercent / 100, color: usageColor(s.usagePercent), height: 14),
        const SizedBox(height: 8),
        Text(context.s.percentMoneyUsed(s.usagePercent.round()), style: mutedText),
        const SizedBox(height: 14),
        if (s.isOverdue)
          NoteBox(context.s.nextAllowancePassed, kind: NoteKind.warning, onTap: onRecordNew)
        else
          _SafeToSpend(allowance: s, semester: semester),
        const Divider(height: 28, color: AppColors.fieldBorder),
        LineItem(context.s.allowance, Money.format(s.allowanceCents)),
        if (s.extraIncomeCents > 0)
          LineItem(context.s.otherIncome, Money.format(s.extraIncomeCents), valueColor: AppColors.teal),
        LineItem(context.s.spent, '−${Money.format(s.spentCents)}'),
        if (setAside > 0) LineItem(context.s.setAside, '−${Money.format(setAside)}'),
        if (onDetails != null)
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(label: context.s.survivalModeLink, onPressed: onDetails),
          ),
      ],
    );
  }
}

/// The daily limit in its own panel. The lower of the allowance and semester
/// limits is used; a short line says when it comes from the semester plan.
class _SafeToSpend extends StatelessWidget {
  final AllowanceSummary allowance;
  final SemesterSummary? semester;
  const _SafeToSpend({required this.allowance, required this.semester});

  @override
  Widget build(BuildContext context) {
    final sem = semester;
    final useSemester =
        sem != null && sem.status == SemesterStatus.ongoing && sem.dailyLimitCents < allowance.dailyLimitCents;
    final limit = useSemester ? sem.dailyLimitCents : allowance.dailyLimitCents;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.s.safeToSpendLabel, style: mutedText),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              text: keepAmounts(Money.format(limit)),
              style: const TextStyle(fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink),
              children: [
                TextSpan(
                  text: ' ${context.s.perDaySlash}',
                  style: const TextStyle(
                      fontSize: AppText.small, fontWeight: FontWeight.w400, color: AppColors.gray600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            useSemester
                ? context.s.daysUntilSemesterEnds(sem.daysRemaining)
                : context.s.daysUntilNextAllowance(allowance.daysRemaining),
            style: mutedText,
          ),
          if (useSemester) ...[
            const Divider(height: 24, color: AppColors.green200),
            Row(
              children: [
                const Icon(Icons.school_outlined, size: 18, color: AppColors.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sem.commitmentsCents + sem.emergencySavingsCents > 0
                        ? context.s.limitAfterSemesterCosts
                        : context.s.limitFollowsSemester,
                    style: const TextStyle(fontSize: AppText.small, color: AppColors.ink, height: 1.4),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
