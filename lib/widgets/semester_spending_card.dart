import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/semester_plan.dart';
import '../models/transaction_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';
import '../utils/spending_series.dart';
import 'dashboard/dashboard_card.dart';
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

    return DashboardCard(
      title: context.s.spendingTitle,
      icon: Icons.bar_chart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              _PeriodChip(
                label: context.s.byDay,
                selected: _period == SpendingPeriod.day,
                onTap: () => setState(() {
                  _period = SpendingPeriod.day;
                  _selected = null;
                }),
              ),
              _PeriodChip(
                label: context.s.byWeek,
                selected: _period == SpendingPeriod.week,
                onTap: () => setState(() {
                  _period = SpendingPeriod.week;
                  _selected = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (series.isEmpty || series.currentIndex == null)
            Text(
              context.s.semesterStartsOn(AppDates.format(widget.plan.startDate)),
              style: const TextStyle(fontSize: 13, color: AppColors.gray600, height: 1.4),
            )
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
            const SizedBox(height: 10),
            const _Legend(),
            const SizedBox(height: 12),
            Row(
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
                Expanded(
                  child: _MiniStat(label: context.s.average, value: Money.format(series.averageCents), hint: context.s.perUnitSoFar(week)),
                ),
                Expanded(
                  child: _MiniStat(
                    label: context.s.planLabel,
                    value: Money.format(series.plannedCents),
                    hint: context.s.perUnit(week),
                    valueColor: AppColors.green700,
                  ),
                ),
              ],
            ),
            if (series.overPlanCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                context.s.aboveThePlan(series.overPlanCount, week),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.amber),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              context.s.planFormula(Money.format(widget.plannedDailyCents)),
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PeriodChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.green700,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.green700 : AppColors.gray300),
      labelStyle: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: selected ? AppColors.onPrimary : AppColors.ink,
      ),
      onSelected: (_) => onTap(),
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
      statusColor = AppColors.amber;
    } else {
      status = context.s.withinPlan;
      statusColor = AppColors.green700;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: over ? AppColors.amberBg : AppColors.green50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Money.format(cents),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.ink, height: 1.1)),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(status,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: statusColor)),
                ),
              ),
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
    Widget box(Color c, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 5),
            Text(text, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
          ],
        );

    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        box(AppColors.green600, context.s.withinPlan),
        box(AppColors.amber, context.s.abovePlan),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(width: 4, height: 2, margin: const EdgeInsets.only(right: 2), color: AppColors.ink),
            const SizedBox(width: 4),
            Text(context.s.planLine, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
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
  final Color valueColor;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.hint,
    this.valueColor = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.gray600, fontWeight: FontWeight.w600)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: valueColor)),
        ),
        Text(hint, style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
      ],
    );
  }
}
