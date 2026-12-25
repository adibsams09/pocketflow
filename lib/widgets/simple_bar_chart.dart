import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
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

  /// Draws a thin line across the chart at this amount (e.g. the average).
  final int? lineAt;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.secondValues,
    this.color = AppColors.teal,
    this.secondColor = AppColors.gold,
    this.height = 140,
    this.labelEvery = 1,
    this.lineAt,
  });

  @override
  Widget build(BuildContext context) {
    final all = [...values, ...?secondValues];
    final max = all.isEmpty ? 0 : all.reduce((a, b) => a > b ? a : b);
    if (max <= 0) {
      return SizedBox(
        height: height * 0.6,
        child: Center(
          child: Text(context.s.noDataForPeriod, style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600)),
        ),
      );
    }

    Widget bar(int v, Color c, double barHeight) => Container(
          height: v <= 0 ? 2 : (v / max * barHeight).clamp(2.0, barHeight).toDouble(),
          decoration: BoxDecoration(
            color: v <= 0 ? AppColors.gray200 : c,
            borderRadius: const BorderRadius.all(Radius.circular(6)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(context.s.maxRm(compactRinggit(max)), style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barHeight = constraints.maxHeight;
              final bars = Row(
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
              final line = lineAt ?? 0;
              if (line <= 0) return bars;
              return Stack(
                children: [
                  Positioned.fill(child: bars),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: (line / max * barHeight).clamp(0.0, barHeight - 1).toDouble(),
                    child: Container(height: 1.5, color: AppColors.outline),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            // Each label gets the width of the bars up to the next label.
            for (var i = 0; i < labels.length; i += labelEvery)
              Expanded(
                flex: labels.length - i < labelEvery ? labels.length - i : labelEvery,
                child: Text(
                  labels[i],
                  textAlign: labelEvery == 1 ? TextAlign.center : TextAlign.start,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
