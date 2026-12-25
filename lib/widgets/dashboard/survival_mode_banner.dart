import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/finance_calculator.dart';
import '../../utils/money.dart';

/// 5. Student Survival Mode — shown only when spending is not on track.
class SurvivalModeBanner extends StatelessWidget {
  final SurvivalAssessment assessment;
  final SurvivalSource source;
  final CategoryTotal? cutBack;

  const SurvivalModeBanner({
    super.key,
    required this.assessment,
    required this.source,
    required this.cutBack,
  });

  @override
  Widget build(BuildContext context) {
    final a = assessment;

    late final Color bg;
    late final Color border;
    late final Color accent;
    late final IconData icon;
    late final String title;
    late final String message;

    final t = context.s;
    final days = t.dayCount(a.daysRemaining);
    final periodName = source == SurvivalSource.allowance ? t.untilNextAllowance : t.untilEndOfSemester;

    switch (a.level) {
      case SurvivalLevel.caution:
        bg = AppColors.amberBg;
        border = const Color(0xFF6A4A2E);
        accent = AppColors.goldLight;
        icon = Icons.speed_outlined;
        title = t.survivalCautionTitle;
        message = t.survivalCautionMessage(Money.format(a.dailyLimitCents), days, Money.format(a.plannedDailyCents));
        break;
      case SurvivalLevel.survival:
        bg = AppColors.amberBg;
        border = const Color(0xFF7A3E2C);
        accent = const Color(0xFFFF8A5C);
        icon = Icons.warning_amber_rounded;
        title = t.survivalOnTitle;
        message = t.survivalOnMessage(periodName, days, Money.format(a.dailyLimitCents));
        break;
      case SurvivalLevel.critical:
        bg = AppColors.redBg;
        border = const Color(0xFF7A2E3E);
        accent = const Color(0xFFFFB4B4);
        icon = Icons.error_outline;
        title = t.survivalCriticalTitle;
        message = a.remainingCents < 0
            ? t.survivalCriticalOver(Money.format(-a.remainingCents), periodName)
            : t.survivalCriticalNothingLeft(periodName);
        break;
      case SurvivalLevel.healthy:
        return const SizedBox.shrink();
    }

    final tips = <String>[
      if (cutBack != null && a.level != SurvivalLevel.caution)
        t.survivalCutBack(cutBack!.name, Money.format(cutBack!.cents)),
      if (a.level == SurvivalLevel.critical || a.level == SurvivalLevel.survival)
        t.survivalEssentialsFirst,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: accent)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: TextStyle(fontSize: 12.5, color: accent, height: 1.4)),
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: TextStyle(fontSize: 12.5, color: accent)),
                  Expanded(child: Text(tip, style: TextStyle(fontSize: 12.5, color: accent, height: 1.4))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            t.survivalBasedOn(source == SurvivalSource.allowance),
            style: TextStyle(fontSize: 10.5, color: accent.withAlpha(180)),
          ),
        ],
      ),
    );
  }
}
