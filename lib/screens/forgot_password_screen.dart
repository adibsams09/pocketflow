import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Password reset in two steps:
///   1. Enter email -> Supabase emails a reset code.
///   2. Enter the code + a new password.
///
/// A code is used instead of a link so no deep-link setup is needed on
/// Android. The Supabase "Reset Password" email template must include
/// {{ .Token }} (see docs/SUPABASE_SETUP.md).
class ForgotPasswordScreen extends StatefulWidget {
  final String? initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail ?? '');
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authService = AuthService();

  bool _codeSent = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendCode({bool isResend = false}) async {
    FocusScope.of(context).unfocus();
    // On resend the email form is no longer shown; the email was
    // already validated in step 1.
    if (!isResend && !(_emailFormKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _authService.sendPasswordResetCode(_emailController.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
      showAppSnackBar(context, 'If this email is registered, a reset code has been sent.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _authService.resetPasswordWithCode(
        email: _emailController.text,
        code: _codeController.text,
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Your password has been updated.');
      // The user is now signed in; AuthGate shows the app.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader('Reset password'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _codeSent
                          ? 'Enter the code sent to ${_emailController.text.trim()} and choose a new password.'
                          : 'Enter the email you registered with. We will send you a code to reset your password.',
                      style: const TextStyle(fontSize: 13.5, color: AppColors.gray700, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    if (_errorMessage != null) ...[
                      ErrorBanner(_errorMessage!),
                      const SizedBox(height: 14),
                    ],
                    if (!_codeSent) _buildEmailStep() else _buildResetStep(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Email',
            controller: _emailController,
            hint: 'name@student.edu.my',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
            enabled: !_isLoading,
            onFieldSubmitted: (_) => _sendCode(),
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Send reset code', onPressed: () => _sendCode(), isLoading: _isLoading),
        ],
      ),
    );
  }

  Widget _buildResetStep() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Reset code',
            controller: _codeController,
            hint: '6-digit code from your email',
            icon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 8,
            validator: Validators.resetCode,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'New password',
            controller: _passwordController,
            hint: 'At least 8 characters, letters and numbers',
            icon: Icons.lock_outline,
            isPassword: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            validator: Validators.newPassword,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Confirm new password',
            controller: _confirmController,
            hint: 'Type the new password again',
            icon: Icons.lock_outline,
            isPassword: true,
            textInputAction: TextInputAction.done,
            validator: Validators.confirmPassword(() => _passwordController.text),
            enabled: !_isLoading,
            onFieldSubmitted: (_) => _resetPassword(),
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Reset password', onPressed: _resetPassword, isLoading: _isLoading),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isLoading ? null : () => _sendCode(isResend: true),
            child: const Text('Resend code', style: TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
