import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dashboard/dashboard_card.dart' show RoundedProgressBar;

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
      width: 44,
      height: 44,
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

  /// Makes the note tappable, with an arrow at the end.
  final VoidCallback? onTap;
  const NoteBox(this.text, {super.key, this.kind = NoteKind.info, this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, color, background, textColor) = switch (kind) {
      NoteKind.info => (Icons.info_outline, AppColors.gray600, AppColors.green50, AppColors.ink),
      NoteKind.good => (Icons.check_circle_outline, AppColors.teal, AppColors.tealBg, AppColors.onTealBg),
      NoteKind.warning => (Icons.warning_amber_rounded, AppColors.orange, AppColors.amberBg, AppColors.onAmberBg),
      NoteKind.error => (Icons.error_outline, AppColors.red, AppColors.redBg, AppColors.onRedBg),
    };
    final note = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
              child: Text(keepAmounts(text),
                  style: TextStyle(fontSize: AppText.small, color: textColor, height: 1.45))),
          if (onTap != null) Icon(Icons.chevron_right, size: 20, color: textColor),
        ],
      ),
    );
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? note : InkWell(onTap: onTap, child: note),
    );
  }
}

// ---------------------------------------------------------------------
// Added in Phase C2 for Transactions, Reports, Savings, Semester, Survival.
// ---------------------------------------------------------------------

/// Keeps "RM" and its number on the same line.
String keepAmounts(String text) => text.replaceAll('RM ', 'RM\u00A0');

/// Muted small text used for labels and explanations.
const mutedText = TextStyle(fontSize: AppText.small, color: AppColors.gray600, height: 1.4);

/// Name of a main tab, at the top of the screen.
class ScreenTitle extends StatelessWidget {
  final String text;
  const ScreenTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            fontFamily: AppFonts.display, fontSize: AppText.title, fontWeight: FontWeight.w700, color: AppColors.ink),
      );
}

/// Heading of a part of a screen, with an optional gold text button.
class SectionTitle extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
                minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 4)),
            child: Text(actionLabel!, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}

/// Plain card with a heading.
class SectionCard extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget child;
  const SectionCard({super.key, required this.title, this.actionLabel, this.onAction, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // The action button is taller than the title, so it needs less room above.
      padding: EdgeInsets.fromLTRB(18, actionLabel == null ? 18 : 8, 18, 18),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title, actionLabel: actionLabel, onAction: onAction),
          SizedBox(height: actionLabel == null ? 14 : 6),
          child,
        ],
      ),
    );
  }
}

/// Small label with a large amount below it.
class Figure extends StatelessWidget {
  final String label;
  final String value;
  final double size;
  final Color color;
  const Figure({
    super.key,
    required this.label,
    required this.value,
    this.size = AppText.section,
    this.color = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: mutedText),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: TextStyle(
                  fontSize: size, fontWeight: FontWeight.w700, color: color, fontFeatures: AppText.tabular)),
        ),
      ],
    );
  }
}

/// One line of a calculation or summary: label left, value right.
class LineItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool strong;
  const LineItem(this.label, this.value, {super.key, this.valueColor = AppColors.ink, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: AppText.body,
                    height: 1.3,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                    color: strong ? AppColors.ink : AppColors.gray700)),
          ),
          const SizedBox(width: 12),
          Text(value,
              style: TextStyle(
                  fontSize: strong ? AppText.section : AppText.body,
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                  color: valueColor,
                  fontFeatures: AppText.tabular)),
        ],
      ),
    );
  }
}

/// Name and amount above a bar. [value] is 0–1; [trailing] is a short text
/// beside the bar, such as a percentage.
class BarRow extends StatelessWidget {
  final String label;
  final String amount;
  final double value;
  final Color color;
  final String? trailing;
  const BarRow({
    super.key,
    required this.label,
    required this.amount,
    required this.value,
    this.color = AppColors.gold,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: AppText.body, color: AppColors.ink, height: 1.3)),
              ),
              const SizedBox(width: 12),
              Text(amount,
                  style: const TextStyle(
                      fontSize: AppText.body,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      fontFeatures: AppText.tabular)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: RoundedProgressBar(value: value, color: color, height: 10)),
              if (trailing != null)
                Container(
                  constraints: const BoxConstraints(minWidth: 46),
                  alignment: Alignment.centerRight,
                  child: Text(trailing!, style: mutedText.copyWith(fontFeatures: AppText.tabular)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Needs (teal) and wants (orange) as two parts of one bar.
class SplitBar extends StatelessWidget {
  final int needsCents;
  final int wantsCents;

  /// Text under each part, such as "Needs RM 190.50 · 90%".
  final String needsText;
  final String wantsText;
  const SplitBar({
    super.key,
    required this.needsCents,
    required this.wantsCents,
    required this.needsText,
    required this.wantsText,
  });

  @override
  Widget build(BuildContext context) {
    Widget part(int cents, Color color) => Expanded(
          flex: cents,
          child: DecoratedBox(
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10))),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 28,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Only parts with spending are drawn (flex must be > 0).
              if (needsCents > 0) part(needsCents, AppColors.teal),
              if (needsCents > 0 && wantsCents > 0) const SizedBox(width: 4),
              if (wantsCents > 0) part(wantsCents, AppColors.orange),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ChartLegend(color: AppColors.teal, text: needsText),
        const SizedBox(height: 6),
        ChartLegend(color: AppColors.orange, text: wantsText),
      ],
    );
  }
}

/// Coloured dot with its meaning.
class ChartLegend extends StatelessWidget {
  final Color color;
  final String text;
  const ChartLegend({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Flexible(
            child: Text(keepAmounts(text), style: const TextStyle(fontSize: AppText.small, color: AppColors.ink))),
      ],
    );
  }
}

/// Filter pill: solid gold when picked, outlined otherwise.
class ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? icon;

  /// Null when a parent (such as a menu button) handles the tap.
  final VoidCallback? onTap;

  /// Shows a small arrow, for a pill that opens a menu.
  final bool opensMenu;
  const ChoicePill({super.key, required this.label, required this.selected, this.icon, this.onTap, this.opensMenu = false});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.onPrimary : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.gold : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.gold : AppColors.fieldBorder, width: 1.4)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: EdgeInsets.fromLTRB(16, 8, opensMenu ? 10 : 16, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 17, color: color), const SizedBox(width: 7)],
                Flexible(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: AppText.small,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: color)),
                ),
                if (opensMenu) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down, size: 18, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Friendly message on the background when a screen has nothing to show.
class EmptyPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  /// An optional button below the text.
  final Widget? action;
  const EmptyPage({super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: AppColors.gold),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: mutedText),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Red text button for deleting, always at the bottom of a screen.
class DangerTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const DangerTextButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size(48, 48)),
        icon: const Icon(Icons.delete_outline, size: 20),
        label: Text(label, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
