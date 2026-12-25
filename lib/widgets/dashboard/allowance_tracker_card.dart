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
        else ...[
          Text(
            keepAmounts(context.s.safeToSpendPerDay(Money.format(s.dailyLimitCents))),
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 2),
          Text(context.s.daysUntilNextAllowance(s.daysRemaining), style: mutedText),
        ],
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
