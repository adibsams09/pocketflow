import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// Shared building blocks of design "A" (25/12/2026), used by the A3 screens:
// one big ring as the main figure, flat tiles and flat rows instead of cards.

/// A big progress ring with free content in the middle. [value] is 0–1.
class BigRing extends StatelessWidget {
  final double value;
  final Color color;
  final double size;
  final double strokeWidth;
  final Widget child;

  const BigRing({
    super.key,
    required this.value,
    this.color = AppColors.gold,
    this.size = 200,
    this.strokeWidth = 14,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The line is drawn half outside its box, so leave room for it.
          SizedBox(
            width: size - strokeWidth,
            height: size - strokeWidth,
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.gray200,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          // The text stays inside the ring, also with a large phone font.
          SizedBox(
            width: size * 0.74,
            height: size * 0.68,
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: child)),
          ),
        ],
      ),
    );
  }
}

/// Label, large figure and a small line below, for the middle of a [BigRing].
class RingFigure extends StatelessWidget {
  final String label;
  final String figure;
  final String? footer;
  final Color color;

  const RingFigure({
    super.key,
    required this.label,
    required this.figure,
    this.footer,
    this.color = AppColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.gray600)),
        const SizedBox(height: 2),
        Text(
          figure,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: color,
            fontFeatures: AppText.tabular,
          ),
        ),
        if (footer != null) ...[
          const SizedBox(height: 2),
          Text(footer!, style: const TextStyle(fontSize: 13, color: AppColors.gray600)),
        ],
      ],
    );
  }
}

/// Small tinted pill under a ring (status or percentage).
class RingChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final Color background;

  const RingChip(
    this.text, {
    super.key,
    this.icon,
    this.color = AppColors.gold,
    this.background = AppColors.green100,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(text, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

/// Flat tile with a label and a value (same look as the Reports summary).
class FlatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const FlatTile({super.key, required this.label, required this.value, this.valueColor = AppColors.ink});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: valueColor)),
          ),
        ],
      ),
    );
  }
}

/// Round icon at the start of a flat row.
class RoundIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;

  const RoundIcon(this.icon, {super.key, this.color = AppColors.gold, this.background = AppColors.surfaceHigh});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

/// Two rings with the same start (refined design C1): a thick outer ring for
/// money and a thin teal one inside it for time. Values are 0–1.
class DoubleRing extends StatelessWidget {
  final double outer;
  final double inner;
  final Color outerColor;
  final Color innerColor;
  final double size;
  final Widget child;

  const DoubleRing({
    super.key,
    required this.outer,
    required this.inner,
    this.outerColor = AppColors.gold,
    this.innerColor = AppColors.teal,
    this.size = 236,
    required this.child,
  });

  Widget _ring(double value, Color color, double diameter, double stroke) => SizedBox(
        width: diameter,
        height: diameter,
        child: CircularProgressIndicator(
          value: value.isNaN ? 0 : value.clamp(0.0, 1.0).toDouble(),
          strokeWidth: stroke,
          strokeCap: StrokeCap.round,
          backgroundColor: AppColors.surfaceHigh,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _ring(outer, outerColor, size - 20, 16),
          _ring(inner, innerColor, size - 52, 6),
          // The text stays inside the rings, also with a large phone font.
          SizedBox(
            width: size - 72,
            height: size * 0.5,
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: child)),
          ),
        ],
      ),
    );
  }
}

/// A row of choices where one is always picked (Day / Week / Month): gold
/// thumb on a dark track, all choices the same width.
class SegmentTrack extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  const SegmentTrack({super.key, required this.labels, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.track,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(child: _segment(i)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(int i) {
    final on = i == selected;
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: on ? AppColors.gold : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onChanged(i),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            child: Text(
              labels[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppText.small,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? AppColors.onPrimary : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Card with a soft indigo light in the top right corner, for the one thing
/// on a screen that should stand out.
class GlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const GlowCard({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const RadialGradient(
            center: Alignment.topRight,
            radius: 1.4,
            colors: [AppColors.cardGlow, AppColors.surface],
          ),
        ),
        child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(18), child: child)),
      ),
    );
  }
}

enum NoteKind { info, good, warning, error }

/// Short message with an icon on a tinted background.
class NoteBox extends StatelessWidget {
  final String text;
  final NoteKind kind;
  const NoteBox(this.text, {super.key, this.kind = NoteKind.info});

  @override
  Widget build(BuildContext context) {
    final (icon, color, background, textColor) = switch (kind) {
      NoteKind.info => (Icons.info_outline, AppColors.gray600, AppColors.green50, AppColors.ink),
      NoteKind.good => (Icons.check_circle_outline, AppColors.teal, AppColors.tealBg, AppColors.onTealBg),
      NoteKind.warning => (Icons.warning_amber_rounded, AppColors.orange, AppColors.amberBg, AppColors.onAmberBg),
      NoteKind.error => (Icons.error_outline, AppColors.red, AppColors.redBg, AppColors.onRedBg),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: AppText.small, color: textColor, height: 1.45))),
        ],
      ),
    );
  }
}
