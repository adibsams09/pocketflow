import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/semester_plan.dart';
import '../models/transaction_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';
import '../utils/spending_series.dart';
import 'design_a.dart';
import 'period_bar_chart.dart';

/// Semester spending by day or by week, compared with the plan.
class SemesterSpendingCard extends StatefulWidget {
  final SemesterPlan plan;
  final Iterable<TransactionRecord> transactions;

  /// Spendable for the semester ÷ number of days.
  final int plannedDailyCents;
  final DateTime? today;

  const SemesterSpendingCard({
    super.key,
    required this.plan,
    required this.transactions,
    required this.plannedDailyCents,
    this.today,
  });

  @override
  State<SemesterSpendingCard> createState() => _SemesterSpendingCardState();
}

class _SemesterSpendingCardState extends State<SemesterSpendingCard> {
  SpendingPeriod _period = SpendingPeriod.week;
  int? _selected;

  String _barLabel(SpendingSeries s, int i) {
    if (s.period == SpendingPeriod.week) return S.current.weekShort(i + 1);
    final d = s.starts[i];
    return d.day == 1 ? AppDates.formatShort(d) : '${d.day}';
  }

  String _periodTitle(SpendingSeries s, int i) {
    final start = s.starts[i];
    final isCurrent = i == s.currentIndex;
    if (s.period == SpendingPeriod.day) {
      return S.current.dayTitle(S.current.weekdayShort(start.weekday), AppDates.formatShort(start), isCurrent);
    }
    var end = start.add(const Duration(days: 6));
    if (end.isAfter(widget.plan.endDate)) end = AppDates.dateOnly(widget.plan.endDate);
    return S.current.weekTitle(i + 1, AppDates.formatShort(start), AppDates.formatShort(end), isCurrent);
  }

  @override
  Widget build(BuildContext context) {
    final series = buildSpendingSeries(
      transactions: widget.transactions,
      start: widget.plan.startDate,
      end: widget.plan.endDate,
      today: widget.today ?? AppDates.today(),
      plannedDailyCents: widget.plannedDailyCents,
      period: _period,
      excludeCategoryKeys: widget.plan.commitmentCategoryKeys,
    );
    final week = _period == SpendingPeriod.week;
    final selected = (_selected != null && _selected! < series.values.length) ? _selected : series.currentIndex;

    return SectionCard(
      title: context.s.spendingTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentTrack(
            labels: [context.s.byDay, context.s.byWeek],
            selected: week ? 1 : 0,
            onChanged: (i) => setState(() {
              _period = i == 1 ? SpendingPeriod.week : SpendingPeriod.day;
              _selected = null;
            }),
          ),
          const SizedBox(height: 12),
          if (series.isEmpty || series.currentIndex == null)
            Text(context.s.semesterStartsOn(AppDates.format(widget.plan.startDate)), style: mutedText)
          else ...[
            if (selected != null) _SelectedPeriod(
              title: _periodTitle(series, selected),
              cents: series.values[selected],
              plannedCents: series.plannedCents,
              future: selected > series.currentIndex!,
            ),
            const SizedBox(height: 12),
            PeriodBarChart(
              key: ValueKey(_period),
              values: series.values,
              labels: [for (var i = 0; i < series.values.length; i++) _barLabel(series, i)],
              plannedCents: series.plannedCents,
              selectedIndex: selected,
              scrollToIndex: series.currentIndex,
              onBarTap: (i) => setState(() => _selected = i),
              showValues: _period == SpendingPeriod.week,
              minBarWidth: _period == SpendingPeriod.week ? 30 : 22,
              height: 170,
            ),
            const SizedBox(height: 12),
            const _Legend(),
            const Divider(height: 32),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MiniStat(
                    label: context.s.highest,
                    value: series.highestIndex == null ? '–' : Money.format(series.values[series.highestIndex!]),
                    hint: series.highestIndex == null
                        ? context.s.nothingSpentYet
                        : (_period == SpendingPeriod.week
                            ? context.s.weekN(series.highestIndex! + 1)
                            : AppDates.formatShort(series.starts[series.highestIndex!])),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(label: context.s.average, value: Money.format(series.averageCents), hint: context.s.perUnitSoFar(week)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    label: context.s.planLabel,
                    value: Money.format(series.plannedCents),
                    hint: context.s.perUnit(week),
                  ),
                ),
              ],
            ),
            if (series.overPlanCount > 0) ...[
              const SizedBox(height: 14),
              NoteBox(context.s.aboveThePlan(series.overPlanCount, week), kind: NoteKind.warning),
            ],
            const SizedBox(height: 12),
            Text(
              context.s.planFormula(Money.format(widget.plannedDailyCents)),
              style: mutedText.copyWith(fontSize: AppText.tiny),
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectedPeriod extends StatelessWidget {
  final String title;
  final int cents;
  final int plannedCents;
  final bool future;

  const _SelectedPeriod({
    required this.title,
    required this.cents,
    required this.plannedCents,
    required this.future,
  });

  @override
  Widget build(BuildContext context) {
    final over = plannedCents > 0 && cents > plannedCents;
    final String status;
    final Color statusColor;
    if (future) {
      status = context.s.notYet;
      statusColor = AppColors.gray600;
    } else if (over) {
      status = context.s.abovePlanBy(Money.format(cents - plannedCents));
      statusColor = AppColors.orange;
    } else {
      status = context.s.withinPlan;
      statusColor = AppColors.teal;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: over ? AppColors.amberBg : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: mutedText),
          const SizedBox(height: 2),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(Money.format(cents),
                  style: const TextStyle(
                      fontSize: AppText.title,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      fontFeatures: AppText.tabular)),
              Text(status,
                  style: TextStyle(fontSize: AppText.small, fontWeight: FontWeight.w700, color: statusColor)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        ChartLegend(color: AppColors.teal, text: context.s.withinPlan),
        ChartLegend(color: AppColors.orange, text: context.s.abovePlan),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(width: 4, height: 2, margin: const EdgeInsets.only(right: 2), color: AppColors.ink),
            const SizedBox(width: 4),
            Text(context.s.planLine, style: const TextStyle(fontSize: AppText.small, color: AppColors.ink)),
          ],
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final String hint;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: mutedText),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ),
        Text(hint, style: mutedText.copyWith(fontSize: AppText.tiny)),
      ],
    );
  }
}
