import 'package:flutter/material.dart';

import '../../constants/student_options.dart';
import '../../l10n/app_strings.dart';
import '../../models/allowance_period.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_utils.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// 1. Student Allowance Tracker — the main dark green card on Home.
class AllowanceTrackerCard extends StatelessWidget {
  final AllowancePeriod? allowance;
  final AllowanceSummary? summary;
  final VoidCallback onSetUp;
  final VoidCallback onEdit;
  final VoidCallback onRecordNew;

  /// Opens the Survival Mode detail screen (null hides the link).
  final VoidCallback? onDetails;

  /// Opens the full allowance screen (null = card is not tappable).
  final VoidCallback? onOpen;

  const AllowanceTrackerCard({
    super.key,
    this.onDetails,
    this.onOpen,
    required this.allowance,
    required this.summary,
    required this.onSetUp,
    required this.onEdit,
    required this.onRecordNew,
  });

  static Color usageColor(double percent) {
    if (percent >= 90) return const Color(0xFFFF8A80);
    if (percent >= 70) return const Color(0xFFFFC46B);
    return AppColors.lime;
  }

  @override
  Widget build(BuildContext context) {
    final hasData = allowance != null && summary != null;
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: hasData ? _content(allowance!, summary!) : _empty(),
    );
    if (!hasData || onOpen == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(22), onTap: onOpen, child: card),
    );
  }

  Widget _label() {
    return Text(
      S.current.allowanceTrackerCaps,
      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6),
    );
  }

  Widget _empty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(),
        const SizedBox(height: 10),
        Text(
          S.current.howLongAllowance,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.white, height: 1.25),
        ),
        const SizedBox(height: 6),
        Text(
          S.current.recordAllowanceHint,
          style: const TextStyle(fontSize: 12.5, color: AppColors.heroMuted, height: 1.4),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: onSetUp,
          icon: const Icon(Icons.add, size: 18),
          label: Text(S.current.setUpAllowance, style: const TextStyle(fontWeight: FontWeight.w800)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.onPrimary,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _content(AllowancePeriod a, AllowanceSummary s) {
    final source = financialSourceFor(a.source);
    final overspent = s.remainingCents < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _label()),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.edit_outlined, size: 18, color: AppColors.heroMuted, semanticLabel: S.current.editAllowance),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(source.icon, size: 14, color: AppColors.heroMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${source.label} · ${AppDates.formatShort(a.receivedDate)} – ${AppDates.format(a.nextAllowanceDate)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.heroMuted, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(overspent ? S.current.overspentBy : S.current.allowanceLeft,
            style: const TextStyle(fontSize: 12, color: AppColors.heroMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            Money.format(s.remainingCents.abs()),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: overspent ? const Color(0xFFFF8A80) : AppColors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        RoundedProgressBar(
          value: s.usagePercent / 100,
          color: usageColor(s.usagePercent),
          backgroundColor: AppColors.white20,
        ),
        const SizedBox(height: 6),
        Text(
          S.current.percentMoneyUsed(s.usagePercent.round()),
          style: const TextStyle(fontSize: 11.5, color: AppColors.heroMuted, fontWeight: FontWeight.w600),
        ),
        if (s.extraIncomeCents > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.add_circle_outline, size: 14, color: AppColors.lime),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  S.current.includesOtherIncome(Money.format(s.extraIncomeCents)),
                  style: const TextStyle(fontSize: 11.5, color: AppColors.lime, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: StatItem(
                label: S.current.allowance,
                value: Money.format(s.allowanceCents),
                labelColor: AppColors.heroMuted,
                valueColor: AppColors.white,
              ),
            ),
            Expanded(
              child: StatItem(
                label: S.current.spent,
                value: Money.format(s.spentCents),
                labelColor: AppColors.heroMuted,
                valueColor: AppColors.white,
              ),
            ),
            Expanded(
              child: StatItem(
                label: S.current.setAside,
                value: Money.format(s.commitmentsCents + s.reservedSavingsCents),
                labelColor: AppColors.heroMuted,
                valueColor: AppColors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.white14, borderRadius: BorderRadius.circular(14)),
          child: s.isOverdue
              ? Row(
                  children: [
                    Expanded(
                      child: Text(
                        S.current.nextAllowancePassed,
                        style: const TextStyle(fontSize: 12, color: AppColors.white, height: 1.35),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: onRecordNew,
                      style: TextButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: AppColors.onPrimary),
                      child: Text(S.current.record, style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                )
              : Row(
                  children: [
                    const Icon(Icons.today_outlined, size: 20, color: AppColors.lime),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.current.safeToSpendPerDay(Money.format(s.dailyLimitCents)),
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.white),
                          ),
                          Text(
                            S.current.daysUntilNextAllowance(s.daysRemaining),
                            style: const TextStyle(fontSize: 11.5, color: AppColors.heroMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        if (onDetails != null || onOpen != null)
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (onDetails != null)
                  TextButton(
                    onPressed: onDetails,
                    style: TextButton.styleFrom(foregroundColor: AppColors.lime),
                    child: Text(S.current.survivalModeLink, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                if (onOpen != null)
                  TextButton(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(foregroundColor: AppColors.lime),
                    child: Text(S.current.historyDetailsLink, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
