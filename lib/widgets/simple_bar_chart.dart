import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../utils/report_calculator.dart';

/// A small vertical bar chart drawn with plain widgets (no extra package).
/// With [secondValues], two bars are drawn per label (e.g. income vs
/// expenses).
class SimpleBarChart extends StatelessWidget {
  final List<int> values;
  final List<int>? secondValues;
  final List<String> labels;
  final Color color;
  final Color secondColor;
  final double height;

  /// Show only every n-th label when there are many bars.
  final int labelEvery;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.secondValues,
    this.color = AppColors.green600,
    this.secondColor = AppColors.amber,
    this.height = 140,
    this.labelEvery = 1,
  });

  @override
  Widget build(BuildContext context) {
    final all = [...values, ...?secondValues];
    final max = all.isEmpty ? 0 : all.reduce((a, b) => a > b ? a : b);
    if (max <= 0) {
      return SizedBox(
        height: height * 0.6,
        child: Center(
          child: Text(context.s.noDataForPeriod, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
        ),
      );
    }

    Widget bar(int v, Color c, double barHeight) => Container(
          height: v <= 0 ? 2 : (v / max * barHeight).clamp(2.0, barHeight).toDouble(),
          decoration: BoxDecoration(
            color: v <= 0 ? AppColors.gray200 : c,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(context.s.maxRm(compactRinggit(max)), style: const TextStyle(fontSize: 10, color: AppColors.gray500)),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barHeight = constraints.maxHeight;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: values.length > 20 ? 1 : 3),
                        child: secondValues == null
                            ? bar(values[i], color, barHeight)
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(child: bar(values[i], color, barHeight)),
                                  const SizedBox(width: 2),
                                  Expanded(child: bar(secondValues![i], secondColor, barHeight)),
                                ],
                              ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Text(
                  i % labelEvery == 0 ? labels[i] : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 9.5, color: AppColors.gray600),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
