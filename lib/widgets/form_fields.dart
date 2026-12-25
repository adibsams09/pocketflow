import 'package:flutter/material.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/validators.dart';

/// Shared input styling so every form in the app looks the same.
InputDecoration appInputDecoration({String? hint, IconData? icon, Widget? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1.4]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.gray500, fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, size: 18, color: AppColors.gray500),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.surfaceHigh,
    isDense: true,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(AppColors.fieldBorder),
    enabledBorder: border(AppColors.fieldBorder),
    disabledBorder: border(AppColors.gray200),
    focusedBorder: border(AppColors.green700, 1.8),
    errorBorder: border(AppColors.red),
    focusedErrorBorder: border(AppColors.red, 1.8),
    errorStyle: const TextStyle(fontSize: 11.5, color: AppColors.red),
    errorMaxLines: 2,
  );
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.gray700),
      ),
    );
  }
}

class FormSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const FormSectionTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.35)),
          ],
        ],
      ),
    );
  }
}

/// Text field with a label above it. Set [isPassword] to get a
/// show/hide toggle.
class AppTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool isPassword;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;

  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.isPassword = false,
    this.enabled = true,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.onFieldSubmitted,
    this.onChanged,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    Widget? suffix;
    if (widget.isPassword) {
      suffix = IconButton(
        tooltip: _obscured ? context.s.showPassword : context.s.hidePassword,
        icon: Icon(
          _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 18,
          color: AppColors.gray500,
        ),
        onPressed: () => setState(() => _obscured = !_obscured),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(widget.label),
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: widget.isPassword && _obscured,
          autocorrect: !widget.isPassword,
          enableSuggestions: !widget.isPassword,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          textCapitalization: widget.textCapitalization,
          maxLength: widget.maxLength,
          validator: widget.validator,
          onFieldSubmitted: widget.onFieldSubmitted,
          onChanged: widget.onChanged,
          style: TextStyle(
            fontSize: 14.5,
            color: widget.enabled ? AppColors.ink : AppColors.gray600,
          ),
          decoration: appInputDecoration(hint: widget.hint, icon: widget.icon, suffix: suffix),
        ),
      ],
    );
  }
}

/// Dropdown with a label above it.
class AppDropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;
  final IconData? icon;
  final String? hint;

  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.icon,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.gray500),
          dropdownColor: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          style: const TextStyle(fontSize: 14.5, color: AppColors.ink),
          decoration: appInputDecoration(hint: hint, icon: icon),
        ),
      ],
    );
  }
}

/// University field: suggests Malaysian universities as the student
/// types, but any university name can be entered.
class UniversityField extends StatefulWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const UniversityField({super.key, required this.controller, this.validator});

  @override
  State<UniversityField> createState() => _UniversityFieldState();
}

class _UniversityFieldState extends State<UniversityField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Iterable<String> _suggestions(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    if (query.isEmpty) return malaysianUniversities;
    return malaysianUniversities.where((u) => u.toLowerCase().contains(query));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(context.s.university),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return RawAutocomplete<String>(
              textEditingController: widget.controller,
              focusNode: _focusNode,
              optionsBuilder: _suggestions,
              fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                return TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  validator: widget.validator,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 150,
                  style: const TextStyle(fontSize: 14.5, color: AppColors.ink),
                  decoration: appInputDecoration(
                    hint: context.s.universityHint,
                    icon: Icons.account_balance_outlined,
                  ),
                );
              },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 240, maxWidth: width),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (context, index) {
                          final option = options.elementAt(index);
                          return ListTile(
                            dense: true,
                            title: Text(option, style: const TextStyle(fontSize: 13.5, color: AppColors.ink)),
                            onTap: () => onSelected(option),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: Text(
            context.s.universityNotListed,
            style: const TextStyle(fontSize: 11, color: AppColors.gray600),
          ),
        ),
      ],
    );
  }
}

/// The gold button: one per screen, for the main action.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const PrimaryButton({super.key, required this.label, required this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.onPrimary,
          // While saving it stays gold (busy); when not allowed it is grey.
          disabledBackgroundColor: isLoading ? AppColors.goldBusy : AppColors.disabledFill,
          disabledForegroundColor: isLoading ? AppColors.onPrimary : AppColors.disabledText,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          shape: appButtonShape,
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onPrimary),
              )
            : Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Outlined button for the second choice.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const SecondaryButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          disabledForegroundColor: AppColors.disabledText,
          side: BorderSide(color: onPressed == null ? AppColors.gray300 : AppColors.outline, width: 1.5),
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          shape: appButtonShape,
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.body, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Red box used to show an error above a form.
class ErrorBanner extends StatelessWidget {
  final String message;
  const ErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.redBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: AppText.small, color: AppColors.onRedBg, fontWeight: FontWeight.w500, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Back button + title row used at the top of pushed screens.
class ScreenHeader extends StatelessWidget {
  final String title;

  /// Design A: large title and a round back button.
  final bool large;
  const ScreenHeader(this.title, {super.key, this.large = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(large ? 19 : 11),
            child: InkWell(
              borderRadius: BorderRadius.circular(large ? 19 : 11),
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(Icons.arrow_back, size: 18, color: AppColors.ink, semanticLabel: context.s.back),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontFamily: large ? AppFonts.display : null,
                    fontSize: large ? AppText.title : 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
          ),
        ],
      ),
    );
  }
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  showAppSnackBarOn(ScaffoldMessenger.of(context), message,
      isError: isError, actionLabel: actionLabel, onAction: onAction);
}

/// Same as [showAppSnackBar] but with a messenger captured earlier (useful
/// after closing a sheet or screen).
void showAppSnackBarOn(
  ScaffoldMessengerState messenger,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: isError ? AppColors.onRed : AppColors.ink)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.red : AppColors.surfaceHigh,
        // Since Flutter 3.38 a snack bar with an action (such as "Undo")
        // stays until tapped. PocketFlow messages always close by themselves;
        // ones with an action stay a little longer so there is time to tap.
        persist: false,
        duration: Duration(seconds: actionLabel == null ? 4 : 6),
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(label: actionLabel, textColor: isError ? AppColors.onRed : AppColors.gold, onPressed: onAction),
      ),
    );
}

/// Asks the user to confirm an action. Returns true if they confirm.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      content: Text(message, style: const TextStyle(fontSize: 13.5, color: AppColors.gray700, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.s.cancel, style: const TextStyle(color: AppColors.gray700, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            confirmLabel,
            style: TextStyle(
              color: isDestructive ? AppColors.red : AppColors.green700,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Amount field in RM. Set [required] to false for optional amounts.
class MoneyField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool required;

  /// Required, but RM 0 is accepted.
  final bool allowZero;
  final bool enabled;
  final String? hint;
  final ValueChanged<String>? onChanged;

  const MoneyField({
    super.key,
    required this.label,
    required this.controller,
    this.required = true,
    this.allowZero = false,
    this.enabled = true,
    this.hint,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          maxLength: 13,
          onChanged: onChanged,
          validator: (v) => Validators.amount(v, required: required, allowZero: allowZero),
          style: const TextStyle(fontSize: 14.5, color: AppColors.ink, fontWeight: FontWeight.w600),
          decoration: appInputDecoration(
            hint: hint ?? (required ? '0.00' : context.s.optionalAmountHint),
            icon: Icons.payments_outlined,
          ).copyWith(
            prefixText: 'RM ',
            prefixStyle: const TextStyle(fontSize: 14.5, color: AppColors.gray600, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Tappable date field that opens the date picker.
class AppDateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool enabled;
  /// Text when no date is chosen (null = "Select date").
  final String? placeholder;
  final String? errorText;

  const AppDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.enabled = true,
    this.placeholder,
    this.errorText,
  });

  Future<void> _pick(BuildContext context) async {
    var initial = value ?? DateTime.now();
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) onChanged(AppDates.dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? () => _pick(context) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: hasError ? AppColors.red : AppColors.fieldBorder, width: 1.4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.gray500),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      value == null ? (placeholder ?? context.s.selectDate) : AppDates.format(value!),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: value == null ? FontWeight.w400 : FontWeight.w600,
                        color: value == null ? AppColors.gray500 : AppColors.ink,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: AppColors.gray500),
                ],
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(errorText!, style: const TextStyle(fontSize: 11.5, color: AppColors.red)),
          ),
      ],
    );
  }
}

/// Light lime box with a tip or explanation.
class InfoBox extends StatelessWidget {
  final String text;
  const InfoBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.green800),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.ink, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
