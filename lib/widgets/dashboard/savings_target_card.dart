import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../utils/auto_budget.dart';
import '../../utils/date_utils.dart';
import '../../utils/money.dart';
import 'dashboard_card.dart';

/// Monthly savings target and what it adds up to by the end of the semester
/// (Phase 5.2). Used on the Budget tab and the Semester screen.
class SavingsTargetCard extends StatelessWidget {
  final AutoBudgetResult? result;
  final SavingsProjection? projection;
  final VoidCallback? onEdit;

  const SavingsTargetCard({super.key, required this.result, required this.projection, this.onEdit});

  static const _note = TextStyle(fontSize: 11.5, color: AppColors.gray600, height: 1.35);
  static const _warn = TextStyle(fontSize: 11.5, color: AppColors.amber, height: 1.35);

  @override
  Widget build(BuildContext context) {
    final r = result;
    return DashboardCard(
      title: context.s.monthlySavings,
      icon: Icons.savings_outlined,
      actionLabel: r == null || onEdit == null ? null : context.s.change,
      onAction: onEdit,
      child: r == null
          ? Text(context.s.addAllowanceForSavings, style: _note)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(context.s.saveAMonth(Money.format(r.savingsTargetCents, withDecimals: false)),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: r.isCustomTarget ? AppColors.green100 : AppColors.limeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(r.isCustomTarget ? context.s.yourTarget : context.s.suggested,
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.green800)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.s.reasonableUpTo(Money.format(r.advice.maxReasonableCents, withDecimals: false)),
                  style: _note,
                ),
                if (!r.targetReasonable)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      context.s.targetTooHigh(Money.format(r.advice.maxReasonableCents, withDecimals: false)),
                      style: _warn,
                    ),
                  ),
                if (r.goalsExceedTarget)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      context.s.goalsNeedInstead(Money.format(r.goalSavingsCents, withDecimals: false)),
                      style: _warn,
                    ),
                  ),
                const Divider(height: 22),
                ..._projection(r),
              ],
            ),
    );
  }

  List<Widget> _projection(AutoBudgetResult r) {
    final p = projection;
    if (p == null) {
      return [
        Text(S.current.addPlanForProjection, style: _note),
      ];
    }
    return [
      Text(S.current.ifYouFollow,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray700)),
      const SizedBox(height: 2),
      Text(
          S.current.amountByDate(Money.format(p.projectedTotalCents < 0 ? 0 : p.projectedTotalCents, withDecimals: false),
              AppDates.format(p.semesterEnd)),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green700)),
      const SizedBox(height: 4),
      Text(
        S.current.planTimesMonths(Money.format(p.targetCents, withDecimals: false), p.totalMonths,
            Money.format(p.plannedTotalCents, withDecimals: false)),
        style: _note,
      ),
      if (p.pastMonths.isNotEmpty) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                S.current.savedSoFar(Money.format(p.savedSoFarCents, withDecimals: false)),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
            Text(p.onTrack ? S.current.onTrack : S.current.behind,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: p.onTrack ? AppColors.green700 : AppColors.amber,
                )),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            for (final m in p.pastMonths)
              Text(
                '${AppDates.formatMonth(m.month).substring(0, 3)} '
                '${Money.format(m.savedCents, withDecimals: false)} ${m.onTrack ? '✓' : '✗'}',
                style: TextStyle(fontSize: 11.5, color: m.onTrack ? AppColors.green700 : AppColors.amber),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(S.current.savedFormula, style: _note),
      ],
    ];
  }
}
