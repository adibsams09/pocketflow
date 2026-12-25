import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';

const String deleteConfirmWord = 'DELETE';

/// True when the student typed the confirmation word exactly (capitals).
bool isDeleteConfirmed(String typed) => typed.trim() == deleteConfirmWord;

/// Wrong current password gets its own message (the login message talks
/// about the email too).
String _authMessage(Object e) {
  if (e is AuthException && e.message.toLowerCase().contains('invalid login credentials')) {
    return S.current.currentPasswordIncorrect;
  }
  return friendlyErrorMessage(e);
}

/// Profile > Privacy & security (Phase 6): what PocketFlow stores, change
/// password, delete account.
class PrivacySecurityScreen extends StatelessWidget {
  const PrivacySecurityScreen({super.key});

  static const _body = TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.45);

  Widget _point(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.green700),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(text, style: _body),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.privacySecurity),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  DashboardCard(
                    title: context.s.yourData,
                    icon: Icons.shield_outlined,
                    child: Column(
                      children: [
                        _point(Icons.person_outline, context.s.whatStoredTitle, context.s.whatStoredText),
                        _point(Icons.lock_outline, context.s.yourPasswordTitle, context.s.yourPasswordText),
                        _point(Icons.visibility_off_outlined, context.s.whoCanSeeTitle, context.s.whoCanSeeText),
                        _point(Icons.phone_android_outlined, context.s.onThisPhoneTitle, context.s.onThisPhoneText),
                        _point(Icons.handshake_outlined, context.s.howUsedTitle, context.s.howUsedText),
                        _point(Icons.delete_sweep_outlined, context.s.yourChoicesTitle, context.s.yourChoicesText),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: context.s.password,
                    icon: Icons.key_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(context.s.changePasswordSub, style: _body),
                        const SizedBox(height: 12),
                        SecondaryButton(
                          label: context.s.changePassword,
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: AppColors.background,
                            shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                            builder: (_) => const _ChangePasswordSheet(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  DashboardCard(
                    title: context.s.deleteAccount,
                    icon: Icons.person_remove_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.s.deleteAccountInfo,
                          style: _body,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => showDialog<void>(
                            context: context,
                            barrierDismissible: false,
                            builder: (_) => const _DeleteAccountDialog(),
                          ),
                          icon: const Icon(Icons.delete_forever_outlined, color: AppColors.red),
                          label: Text(context.s.deleteMyAccount,
                              style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.red),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthService().changePassword(currentPassword: _current.text, newPassword: _new.text);
      navigator.pop();
      showAppSnackBarOn(messenger, S.current.passwordChanged);
    } catch (e) {
      if (mounted) setState(() => _error = _authMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.s.changePassword,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 14),
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              AppTextField(
                label: context.s.currentPassword,
                controller: _current,
                isPassword: true,
                icon: Icons.lock_outline,
                enabled: !_isSaving,
                validator: Validators.loginPassword,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: context.s.newPassword,
                controller: _new,
                isPassword: true,
                icon: Icons.lock_reset,
                hint: context.s.newPasswordHint,
                enabled: !_isSaving,
                validator: Validators.newPassword,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: context.s.confirmNewPassword,
                controller: _confirm,
                isPassword: true,
                icon: Icons.lock_reset,
                enabled: !_isSaving,
                validator: Validators.confirmPassword(() => _new.text),
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: context.s.saveNewPassword, onPressed: _save, isLoading: _isSaving),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  final _word = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _word.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      await AuthService().deleteAccount(password: _password.text);
      // Signed out: close everything; the app returns to the Welcome screen.
      navigator.popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _authMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = isDeleteConfirmed(_word.text) && _password.text.isNotEmpty;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(context.s.deleteYourAccountQ,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.red)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.s.deleteAccountWarning,
              style: const TextStyle(fontSize: 13, color: AppColors.gray700, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _password,
              enabled: !_busy,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.s.passwordHint,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            Text(context.s.typeToConfirm(deleteConfirmWord),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
            const SizedBox(height: 6),
            TextField(
              controller: _word,
              enabled: !_busy,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: deleteConfirmWord,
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
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(context.s.cancel, style: const TextStyle(color: AppColors.gray700, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: ready && !_busy ? _delete : null,
          child: _busy
              ? const SizedBox(
                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red))
              : Text(context.s.deleteAccount,
                  style: TextStyle(color: ready ? AppColors.red : AppColors.gray300, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
