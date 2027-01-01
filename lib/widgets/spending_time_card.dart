import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';
import '../utils/report_calculator.dart';
import 'design_a.dart';

/// Spending in one month, per day or per week (Reports).
///  - The whole month is always drawn, so the bars stay thin from day 1.
///  - Tap or slide over the bars to read the amount of a day or week.
///  - The dashed line is the average so far.
class SpendingTimeCard extends StatefulWidget {
  final DateTime month;

  /// The days so far, from [dailyExpenses]. Empty for a future month.
  final List<DayAmount> days;
  const SpendingTimeCard({super.key, required this.month, required this.days});

  @override
  State<SpendingTimeCard> createState() => _SpendingTimeCardState();
}

class _SpendingTimeCardState extends State<SpendingTimeCard> {
  bool _weekly = false;
  int? _selected; // null = the latest day or week with spending

  @override
  void didUpdateWidget(SpendingTimeCard old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.s;
    return SectionCard(
      title: _weekly ? t.weeklySpending : t.dailySpending,
      child: widget.days.isEmpty ? Text(t.monthNotStarted, style: mutedText) : _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final t = context.s;
    final days = widget.days;
    final weeks = weeksOfMonth(days);
    final values = _weekly ? [for (final w in weeks) w.cents] : [for (final d in days) d.cents];
    final total = values.fold<int>(0, (s, v) => s + v);
    if (total == 0) return Text(t.noExpensesThisMonth, style: mutedText);

    final lastDay = AppDates.lastOfMonth(widget.month).day;
    final slots = _weekly ? (lastDay + 6) ~/ 7 : lastDay;
    final average = Money.divide(total, values.length);
    final selected = (_selected ?? values.lastIndexWhere((v) => v > 0)).clamp(0, values.length - 1).toInt();

    String weekLabel(int i) {
      final end = (i + 1) * 7;
      final from = i * 7 + 1;
      final to = end > lastDay ? lastDay : end;
      return from == to ? '$from' : '$from–$to';
    }

    final selectedLabel = _weekly
        ? '${weekLabel(selected)} ${AppDates.formatMonth(widget.month)}'
        : AppDates.format(days[selected].day);
    final averageText = keepAmounts(
        _weekly ? t.averagePerWeek(Money.format(average)) : t.averagePerDay(Money.format(average)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentTrack(
          labels: [t.periodDay, t.periodWeek],
          selected: _weekly ? 1 : 0,
          onChanged: (i) => setState(() {
            _weekly = i == 1;
            _selected = null;
          }),
        ),
        const SizedBox(height: 16),
        Figure(label: selectedLabel, value: Money.format(values[selected])),
        const SizedBox(height: 14),
        Semantics(
          label: '$selectedLabel, ${Money.format(values[selected])}. $averageText',
          child: _Bars(
            values: values,
            slots: slots,
            average: average,
            selected: selected,
            onSelect: (i) {
              if (i != selected) setState(() => _selected = i);
            },
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(child: _weekly ? _weekLabels(slots, selected, weekLabel) : _dayLabels(slots)),
        const SizedBox(height: 12),
        Row(
          children: [
            const SizedBox(width: 18, height: 2, child: CustomPaint(painter: _DashPainter())),
            const SizedBox(width: 8),
            Expanded(child: Text(averageText, style: mutedText)),
          ],
        ),
      ],
    );
  }

  /// "1 Jan", "8 Jan", ...: the same starts as the weeks. Each label starts
  /// under its bar; the 29th is lined up with the right edge instead, and is
  /// left out on very narrow phones. Large text is limited here because the
  /// chosen date is also shown in full above the chart.
  Widget _dayLabels(int slots) {
    Widget label(int day) => Text(
          AppDates.formatShort(DateTime(widget.month.year, widget.month.month, day)),
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600),
        );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            SizedBox(width: constraints.maxWidth, child: label(1)),
            for (var day = 8; day <= 22; day += 7)
              Positioned(left: (day - 1) * constraints.maxWidth / slots, child: label(day)),
            if (slots >= 29 && constraints.maxWidth >= 270) Positioned(right: 0, child: label(29)),
          ],
        ),
      ),
    );
  }

  Widget _weekLabels(int slots, int selected, String Function(int) label) => Row(
        children: [
          for (var i = 0; i < slots; i++)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label(i),
                    style: TextStyle(
                      fontSize: AppText.tiny,
                      fontWeight: i == selected ? FontWeight.w700 : FontWeight.w400,
                      color: i == selected ? AppColors.ink : AppColors.gray600,
                    )),
              ),
            ),
        ],
      );
}

/// The bars themselves. Days or weeks still to come are short, faint marks.
class _Bars extends StatelessWidget {
  final List<int> values;
  final int slots;
  final int average;
  final int selected;
  final ValueChanged<int> onSelect;
  const _Bars({
    required this.values,
    required this.slots,
    required this.average,
    required this.selected,
    required this.onSelect,
  });

  static const _height = 120.0;
  static const _maxBar = 32.0;

  @override
  Widget build(BuildContext context) {
    final max = values.reduce((a, b) => a > b ? a : b);
    return LayoutBuilder(builder: (context, constraints) {
      final slot = constraints.maxWidth / slots;
      final barWidth = (slot - 2).clamp(2.0, _maxBar).toDouble();
      void pick(Offset p) => onSelect((p.dx / slot).floor().clamp(0, values.length - 1).toInt());

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => pick(d.localPosition),
        onHorizontalDragUpdate: (d) => pick(d.localPosition),
        child: SizedBox(
          height: _height,
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < slots; i++)
                    SizedBox(width: slot, child: Center(heightFactor: 1, child: _bar(i, barWidth, max))),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: (average / max * _height).clamp(0.0, _height - 2).toDouble(),
                height: 2,
                child: const IgnorePointer(child: CustomPaint(painter: _DashPainter())),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _bar(int i, double width, int max) {
    final value = i < values.length ? values[i] : 0;
    final empty = value <= 0;
    return Container(
      width: width,
      height: empty ? 3 : (value / max * _height).clamp(4.0, _height).toDouble(),
      decoration: BoxDecoration(
        color: empty
            ? AppColors.surfaceHigh
            : (i == selected ? AppColors.gold : AppColors.gold.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(empty ? 1 : 4)),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.muted
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + 4).clamp(0, size.width).toDouble(), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
