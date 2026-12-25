import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

const String resetConfirmWord = 'RESET';

/// True when the student typed the confirmation word (spaces ignored,
/// must be capital letters so it cannot happen by accident).
bool isResetConfirmed(String typed) => typed.trim() == resetConfirmWord;

/// Asks the student to type RESET, then deletes all their records.
/// Returns true when the data was reset.
Future<bool> showResetDataDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ResetDataDialog(),
  );
  return result ?? false;
}

class _ResetDataDialog extends StatefulWidget {
  const _ResetDataDialog();

  @override
  State<_ResetDataDialog> createState() => _ResetDataDialogState();
}

class _ResetDataDialogState extends State<_ResetDataDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<DashboardProvider>().resetAllData();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = friendlyErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = isResetConfirmed(_controller.text);
    return AppDialog(
      icon: Icons.warning_amber_rounded,
      color: AppColors.red,
      title: context.s.resetAllMyDataQ,
      buttons: [
        DangerButton(label: context.s.deleteEverything, onPressed: confirmed ? _reset : null, isLoading: _busy),
        QuietButton(label: context.s.cancel, onPressed: _busy ? null : () => Navigator.of(context).pop(false)),
      ],
      children: [
        Text(context.s.resetDeletesAll, style: mutedText),
        const SizedBox(height: 8),
        Text(context.s.resetKeepsAccount,
            style: const TextStyle(
                fontSize: AppText.small, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.4)),
        const SizedBox(height: 16),
        AppTextField(
          label: context.s.typeToConfirm(resetConfirmWord),
          controller: _controller,
          enabled: !_busy,
          hint: resetConfirmWord,
          helper: context.s.buttonOnAfterWord,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
        ),
        if (_error != null) ...[const SizedBox(height: 10), FieldError(_error!)],
      ],
    );
  }
}
