import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Rounded card used by every dashboard section.
class DashboardCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget child;

  /// Makes the whole card tappable (opens a full screen).
  final VoidCallback? onTap;

  /// Small link text shown at the bottom of a tappable card.
  final String? tapHint;

  /// Makes the title row tappable, to explain what the card means.
  final VoidCallback? onHelp;

  const DashboardCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.actionLabel,
    this.onAction,
    this.onTap,
    this.tapHint,
    this.onHelp,
  });

  Widget _titleRow(BuildContext context, {required List<Widget> children}) {
    final row = Row(children: children);
    if (onHelp == null) return row;
    return Tooltip(
      message: context.s.whatIsThis,
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onHelp,
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: row),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(
            context,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: AppColors.green700),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(actionLabel!,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.green700)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
          if (onTap != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Text('${tapHint ?? context.s.viewDetails} ›',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.green700)),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(24), onTap: onTap, child: card),
    );
  }
}

/// Friendly message shown inside a card when there is no data yet.
class EmptyStateContent extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  const EmptyStateContent({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(color: AppColors.limeBg, shape: BoxShape.circle),
          child: Icon(icon, size: 24, color: AppColors.green700),
        ),
        const SizedBox(height: 10),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 4),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.small, color: AppColors.gray600, height: 1.4)),
        if (buttonLabel != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.outline, width: 1.5),
              minimumSize: const Size(0, 48),
              shape: appButtonShape,
            ),
            child: Text(buttonLabel!, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ],
    );
  }
}

/// Rounded progress bar. [value] is 0.0 – 1.0.
class RoundedProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color backgroundColor;
  final double height;

  const RoundedProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.backgroundColor = AppColors.track,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: v,
        minHeight: height,
        color: color,
        backgroundColor: backgroundColor,
      ),
    );
  }
}

/// Small label + value pair used in summary rows.
class StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  const StatItem({
    super.key,
    required this.label,
    required this.value,
    this.labelColor = AppColors.gray600,
    this.valueColor = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: AppText.tiny, color: labelColor, fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700, color: valueColor, fontFeatures: AppText.tabular)),
        ),
      ],
    );
  }
}
