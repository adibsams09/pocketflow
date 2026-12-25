import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/report_calculator.dart';

/// Bar chart for spending per day or per week (plain widgets, no package).
///  - A dashed line marks the planned amount; bars above it turn orange.
///  - The selected bar has a darker outline; tap a bar to select it.
///  - Many bars scroll sideways and open at [scrollToIndex].
class PeriodBarChart extends StatefulWidget {
  final List<int> values;

  /// One label per bar; use '' to leave a bar unlabelled.
  final List<String> labels;
  final int? plannedCents;

  /// Bar drawn with an outline and a bold label.
  final int? selectedIndex;

  /// Bar to bring into view when the chart first appears.
  final int? scrollToIndex;
  final ValueChanged<int>? onBarTap;

  /// Narrowest bar before the chart starts to scroll sideways.
  final double minBarWidth;

  /// Show the amount above each bar (best for a small number of bars).
  final bool showValues;
  final double height;

  const PeriodBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.plannedCents,
    this.selectedIndex,
    this.scrollToIndex,
    this.onBarTap,
    this.minBarWidth = 14,
    this.showValues = false,
    this.height = 150,
  });

  @override
  State<PeriodBarChart> createState() => _PeriodBarChartState();
}

class _PeriodBarChartState extends State<PeriodBarChart> {
  final _scroll = ScrollController();
  static const _maxBar = 40.0;
  static const _gap = 6.0;
  static const _valueSpace = 16.0;
  static const _labelSpace = 20.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  @override
  void didUpdateWidget(PeriodBarChart old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length || old.minBarWidth != widget.minBarWidth) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
    }
  }

  void _showCurrent() {
    final i = widget.scrollToIndex;
    if (!mounted || i == null || !_scroll.hasClients) return;
    final slot = widget.minBarWidth + _gap;
    // Keep a few bars after the target visible when there are any.
    final target = (i + 3) * slot - _scroll.position.viewportDimension;
    _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.values;
    if (values.isEmpty) return SizedBox(height: widget.height);
    final planned = widget.plannedCents ?? 0;
    final top = [...values, planned, 1].reduce((a, b) => a > b ? a : b);
    final barArea = widget.height - _valueSpace - _labelSpace;

    return LayoutBuilder(builder: (context, constraints) {
      final minBar = widget.minBarWidth;
      final natural = values.length * (minBar + _gap);
      final fits = natural <= constraints.maxWidth;
      final barWidth = fits
          ? ((constraints.maxWidth / values.length) - _gap).clamp(minBar, _maxBar < minBar ? minBar : _maxBar).toDouble()
          : minBar;
      final width = values.length * (barWidth + _gap);

      final chart = SizedBox(
        width: width,
        height: widget.height,
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++) _bar(i, barWidth, top, barArea, planned),
              ],
            ),
            if (planned > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: _labelSpace + planned / top * barArea,
                child: const IgnorePointer(
                  child: CustomPaint(painter: _DashedLinePainter(), size: Size(double.infinity, 1.5)),
                ),
              ),
          ],
        ),
      );

      if (fits) return chart;
      return SingleChildScrollView(controller: _scroll, scrollDirection: Axis.horizontal, child: chart);
    });
  }

  Widget _bar(int i, double barWidth, int top, double barArea, int planned) {
    final value = widget.values[i];
    final selected = i == widget.selectedIndex;
    final label = i < widget.labels.length ? widget.labels[i] : '';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onBarTap == null ? null : () => widget.onBarTap!(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _gap / 2),
        child: SizedBox(
          width: barWidth,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: _valueSpace,
                child: widget.showValues && value > 0
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(compactRinggit(value),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.gray700)),
                      )
                    : null,
              ),
              Container(
                height: value <= 0 ? 3 : (value / top * barArea).clamp(3.0, barArea).toDouble(),
                decoration: BoxDecoration(
                  color: value <= 0
                      ? AppColors.gray200
                      : (planned > 0 && value > planned ? AppColors.amber : AppColors.green600),
                  borderRadius: BorderRadius.circular(4),
                  border: selected ? Border.all(color: AppColors.ink, width: 2) : null,
                ),
              ),
              SizedBox(
                height: _labelSpace,
                child: label.isEmpty
                    ? null
                    : Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected ? AppColors.ink : AppColors.gray600,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.5;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset((x + 6).clamp(0, size.width).toDouble(), 0), paint);
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
