import 'package:flutter/material.dart';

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

    final days = '${a.daysRemaining} ${a.daysRemaining == 1 ? 'day' : 'days'}';
    final periodName = source == SurvivalSource.allowance ? 'your next allowance' : 'the end of the semester';

    switch (a.level) {
      case SurvivalLevel.caution:
        bg = AppColors.amberBg;
        border = const Color(0xFFF0DBAE);
        accent = const Color(0xFF9A6A1C);
        icon = Icons.speed_outlined;
        title = 'You are spending a bit fast';
        message = 'Keep daily spending under ${Money.format(a.dailyLimitCents)} for the next $days '
            '(planned: ${Money.format(a.plannedDailyCents)}).';
        break;
      case SurvivalLevel.survival:
        bg = const Color(0xFFFDEBDD);
        border = const Color(0xFFF5C9A6);
        accent = const Color(0xFFB2541B);
        icon = Icons.warning_amber_rounded;
        title = 'Survival Mode is on';
        message = 'Your balance is running low. To last until $periodName ($days), '
            'spend at most ${Money.format(a.dailyLimitCents)} per day.';
        break;
      case SurvivalLevel.critical:
        bg = AppColors.redBg;
        border = const Color(0xFFF2C4C2);
        accent = const Color(0xFF8A2C2A);
        icon = Icons.error_outline;
        title = 'You have used up this budget';
        message = a.remainingCents < 0
            ? 'You are ${Money.format(-a.remainingCents)} over. Spend only on essentials until $periodName.'
            : 'Nothing is left to spend until $periodName. Spend only on essentials.';
        break;
      case SurvivalLevel.healthy:
        return const SizedBox.shrink();
    }

    final tips = <String>[
      if (cutBack != null && a.level != SurvivalLevel.caution)
        'Cut back on ${cutBack!.name} (${Money.format(cutBack!.cents)} spent so far).',
      if (a.level == SurvivalLevel.critical || a.level == SurvivalLevel.survival)
        'Put essentials first: food, accommodation and transport.',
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
            'Based on your ${source == SurvivalSource.allowance ? 'allowance' : 'semester plan'} and recorded expenses. '
            'Guidance only, not a guarantee.',
            style: TextStyle(fontSize: 10.5, color: accent.withAlpha(180)),
          ),
        ],
      ),
    );
  }
}
