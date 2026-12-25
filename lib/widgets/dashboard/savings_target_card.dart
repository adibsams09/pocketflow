import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/auto_budget.dart';
import '../../utils/date_utils.dart';
import '../../utils/money.dart';
import '../design_a.dart';
import 'dashboard_card.dart';

/// Monthly savings target and what it adds up to by the end of the semester
/// (Phase 5.2). Used on the Budget tab and the Semester screen.
class SavingsTargetCard extends StatelessWidget {
  final AutoBudgetResult? result;
  final SavingsProjection? projection;
  final VoidCallback? onEdit;

  const SavingsTargetCard({super.key, required this.result, required this.projection, this.onEdit});

  static const _note = TextStyle(fontSize: AppText.small, color: AppColors.gray600, height: 1.4);

  static String _rm(int cents) => Money.format(cents, withDecimals: false);

  @override
  Widget build(BuildContext context) {
    final r = result;
    final t = context.s;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const RoundIcon(Icons.savings_outlined, color: AppColors.teal),
              const SizedBox(width: 12),
              Expanded(
                child: Text(t.monthlySavings,
                    style: const TextStyle(
                        fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              if (r != null && onEdit != null)
                TextButton(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: Text(t.change,
                      style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (r == null)
            Text(t.addAllowanceForSavings, style: _note)
          else ...[
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(t.amountPerMonth(_rm(r.savingsTargetCents)),
                    style: const TextStyle(
                        fontSize: AppText.title,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        fontFeatures: AppText.tabular)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(99)),
                  child: Text(r.isCustomTarget ? t.yourTarget : t.suggested,
                      style: const TextStyle(fontSize: AppText.tiny, fontWeight: FontWeight.w500, color: AppColors.ink)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(t.reasonableUpTo(_rm(r.advice.maxReasonableCents)), style: _note),
            if (!r.targetReasonable) ...[
              const SizedBox(height: 12),
              NoteBox(t.targetTooHigh(_rm(r.advice.maxReasonableCents)), kind: NoteKind.warning),
            ],
            if (r.goalsExceedTarget) ...[
              const SizedBox(height: 12),
              NoteBox(t.goalsNeedInstead(_rm(r.goalSavingsCents))),
            ],
            const Divider(height: 32),
            ..._projection(t),
          ],
        ],
      ),
    );
  }

  List<Widget> _projection(S t) {
    final p = projection;
    if (p == null) return [Text(t.addPlanForProjection, style: _note)];
    final total = p.projectedTotalCents < 0 ? 0 : p.projectedTotalCents;
    final saved = p.savedSoFarCents < 0 ? 0 : p.savedSoFarCents;
    return [
      Text(t.savedByDate(AppDates.format(p.semesterEnd)), style: _note),
      const SizedBox(height: 2),
      Text(_rm(total),
          style: const TextStyle(
              fontSize: AppText.title,
              fontWeight: FontWeight.w700,
              color: AppColors.teal,
              fontFeatures: AppText.tabular)),
      const SizedBox(height: 4),
      Text(t.planTimesMonths(_rm(p.targetCents), p.totalMonths, _rm(p.plannedTotalCents)), style: _note),
      if (p.pastMonths.isNotEmpty) ...[
        const SizedBox(height: 14),
        RoundedProgressBar(
          value: p.plannedTotalCents <= 0 ? 0 : saved / p.plannedTotalCents,
          color: p.onTrack ? AppColors.teal : AppColors.orange,
          height: 10,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(t.savedSoFar(_rm(p.savedSoFarCents)),
                style: const TextStyle(fontSize: AppText.small, fontWeight: FontWeight.w500, color: AppColors.ink)),
            Text(p.onTrack ? t.onTrack : t.behind,
                style: TextStyle(
                  fontSize: AppText.small,
                  fontWeight: FontWeight.w700,
                  color: p.onTrack ? AppColors.teal : AppColors.orange,
                )),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final m in p.pastMonths) _MonthChip(m)],
        ),
        const SizedBox(height: 10),
        Text(t.savedFormula, style: _note.copyWith(fontSize: AppText.tiny)),
      ],
    ];
  }
}

/// One past month: saved amount with a tick when the target was reached.
class _MonthChip extends StatelessWidget {
  final MonthSaving month;
  const _MonthChip(this.month);

  @override
  Widget build(BuildContext context) {
    final color = month.onTrack ? AppColors.teal : AppColors.orange;
    return Semantics(
      label: '${AppDates.formatMonth(month.month)}, ${Money.format(month.savedCents, withDecimals: false)}, '
          '${month.onTrack ? context.s.onTrack : context.s.behind}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(month.onTrack ? Icons.check_circle : Icons.remove_circle, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              '${AppDates.formatMonth(month.month).substring(0, 3)} '
              '${Money.format(month.savedCents, withDecimals: false)}',
              style: const TextStyle(fontSize: AppText.small, color: AppColors.ink, fontFeatures: AppText.tabular),
            ),
          ],
        ),
      ),
    );
  }
}
