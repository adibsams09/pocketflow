import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'design_a.dart';

// Shared parts of forms, bottom sheets and dialogs (refined design C3).
// Exported by form_fields.dart, so a screen needs only that one import.

/// Heading font for the title of a pushed screen, sheet or dialog.
const _titleStyle =
    TextStyle(fontFamily: AppFonts.display, fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.2);

/// Opens a bottom sheet with the look every sheet shares. The content should
/// be an [AppSheet].
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: builder,
  );
}

/// Handle, title and scrolling content of a bottom sheet. It moves up above
/// the keyboard.
class AppSheet extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final List<Widget> children;
  const AppSheet({super.key, this.title, this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.fieldBorder, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              if (title != null) ...[
                Text(title!, style: _titleStyle),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(keepAmounts(subtitle!), style: mutedText),
                ],
                const SizedBox(height: 16),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog with an icon, a title, content and full-width buttons under each
/// other.
class AppDialog extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<Widget> children;
  final List<Widget> buttons;
  const AppDialog({
    super.key,
    required this.icon,
    this.color = AppColors.gold,
    required this.title,
    required this.children,
    required this.buttons,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(height: 14),
              Text(title, style: _titleStyle),
              const SizedBox(height: 10),
              ...children,
              const SizedBox(height: 20),
              for (var i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(height: 4),
                SizedBox(width: double.infinity, child: buttons[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Red button for a step that deletes something. [outlined] is for a button
/// that only opens the confirmation.
class DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool outlined;
  final IconData? icon;
  const DangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.outlined = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox(
            height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onRed))
        : ButtonLabel(label, icon: icon);
    if (outlined) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(color: AppColors.red, width: 1.5),
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          shape: appButtonShape,
        ),
        child: child,
      );
    }
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.red,
        foregroundColor: AppColors.onRed,
        disabledBackgroundColor: isLoading ? AppColors.red : AppColors.disabledFill,
        disabledForegroundColor: AppColors.disabledText,
        minimumSize: const Size(double.infinity, 52),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        shape: appButtonShape,
        elevation: 0,
      ),
      child: child,
    );
  }
}

/// Text of a large button, with an optional icon in front.
class ButtonLabel extends StatelessWidget {
  final String text;
  final IconData? icon;
  const ButtonLabel(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    final label = Text(keepAmounts(text),
        textAlign: TextAlign.center, style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700));
    if (icon == null) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Icon(icon, size: 20), const SizedBox(width: 8), Flexible(child: label)],
    );
  }
}

/// Gold text without a box, for the least important choice.
class QuietButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const QuietButton({super.key, required this.label, required this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.gold,
        disabledForegroundColor: AppColors.gray500,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: appButtonShape,
      ),
      child: ButtonLabel(label, icon: icon),
    );
  }
}

/// Setting with an explanation and a switch. The whole row can be tapped.
class SwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const SwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: AppText.body, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.3)),
                    if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: mutedText)],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fields that are rarely needed, hidden behind an outlined button. They stay
/// part of the form while hidden.
class MoreOptions extends StatefulWidget {
  final String label;
  final bool initiallyOpen;
  final List<Widget> children;
  const MoreOptions({super.key, required this.label, this.initiallyOpen = false, required this.children});

  @override
  State<MoreOptions> createState() => _MoreOptionsState();
}

class _MoreOptionsState extends State<MoreOptions> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: OutlinedButton(
            onPressed: () => setState(() => _open = !_open),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.fieldBorder, width: 1.5),
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Text(widget.label,
                        style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w500))),
                const SizedBox(width: 8),
                Icon(_open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.gray600),
              ],
            ),
          ),
        ),
        Visibility(
          visible: _open,
          maintainState: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children),
          ),
        ),
      ],
    );
  }
}

/// Error under a field: a small icon and red text.
class FieldError extends StatelessWidget {
  final String text;
  const FieldError(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.red),
        ),
        const SizedBox(width: 6),
        Expanded(
            child: Text(text, style: const TextStyle(fontSize: AppText.small, color: AppColors.red, height: 1.3))),
      ],
    );
  }
}

/// Icon, title and arrow: opens another screen.
class NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool danger;
  final Color iconColor;

  /// Shown at the end instead of the arrow.
  final Widget? trailing;
  final VoidCallback? onTap;
  const NavRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.danger = false,
    this.iconColor = AppColors.gold,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                RoundIcon(icon, color: danger ? AppColors.red : iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: AppText.body,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                              color: danger ? AppColors.red : AppColors.ink)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(keepAmounts(subtitle!), style: mutedText.copyWith(color: subtitleColor)),
                      ],
                    ],
                  ),
                ),
                if (trailing != null)
                  Padding(padding: const EdgeInsets.only(left: 8), child: trailing!)
                else if (onTap != null && !danger)
                  const Icon(Icons.chevron_right, size: 20, color: AppColors.gray500),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title row at the top of a pushed screen, with a round back button.
class ScreenHeader extends StatelessWidget {
  final String title;

  /// Optional button at the right, such as settings.
  final Widget? trailing;
  const ScreenHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        children: [
          CircleButton(
              icon: Icons.arrow_back, tooltip: context.s.back, onPressed: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: _titleStyle)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Round 48 px icon button.
class CircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  const CircleButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: AppColors.surfaceHigh,
        disabledBackgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        disabledForegroundColor: AppColors.gray500,
      ),
      icon: Icon(icon, size: 21),
    );
  }
}
