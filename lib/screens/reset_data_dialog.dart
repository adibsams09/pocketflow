import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';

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
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(context.s.resetAllMyDataQ,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.red)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.s.resetDeletesAll,
              style: const TextStyle(fontSize: 13, color: AppColors.gray700, height: 1.4),
            ),
            const SizedBox(height: 8),
            Text(
              context.s.resetKeepsAccount,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.4),
            ),
            const SizedBox(height: 14),
            Text(context.s.typeToConfirm(resetConfirmWord),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
            const SizedBox(height: 6),
            TextField(
              controller: _controller,
              enabled: !_busy,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: resetConfirmWord,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(context.s.cancel, style: const TextStyle(color: AppColors.gray700, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: confirmed && !_busy ? _reset : null,
          child: _busy
              ? const SizedBox(
                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red))
              : Text(context.s.deleteEverything,
                  style: TextStyle(
                    color: confirmed ? AppColors.red : AppColors.gray300,
                    fontWeight: FontWeight.w700,
                  )),
        ),
      ],
    );
  }
}
