import 'package:flutter/material.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';
import 'login_screen.dart';

/// Student registration: account details + academic profile.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _universityController = TextEditingController();
  final _programmeController = TextEditingController();
  late final _authService = AuthService();

  int? _yearOfStudy;
  int? _semester;
  String? _financialSource;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _universityController.dispose();
    _programmeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final signedIn = await _authService.registerStudent(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _nameController.text,
        university: _universityController.text,
        programme: _programmeController.text,
        yearOfStudy: _yearOfStudy!,
        currentSemester: _semester!,
        mainFinancialSource: _financialSource!,
      );
      if (!mounted) return;

      if (signedIn) {
        // AuthGate (the first route) switches to the app automatically.
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // Email confirmation is required before the first login.
      final email = _emailController.text.trim();
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AppDialog(
          icon: Icons.mail_outline,
          color: AppColors.teal,
          title: context.s.verifyEmailTitle,
          buttons: [
            PrimaryButton(label: context.s.goToLogin, onPressed: () => Navigator.of(dialogContext).pop()),
          ],
          children: [
            Text(context.s.verifyEmailMessage(email),
                style: const TextStyle(fontSize: AppText.body, color: AppColors.gray700, height: 1.45)),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LoginScreen(initialEmail: email)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.createStudentAccount),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_errorMessage != null) ...[
                          ErrorBanner(_errorMessage!),
                          const SizedBox(height: 16),
                        ],
                        FormSectionTitle(context.s.accountDetails),
                        AppTextField(
                          label: context.s.fullName,
                          controller: _nameController,
                          hint: context.s.fullNameHint,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          maxLength: 100,
                          validator: Validators.fullName,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: context.s.email,
                          controller: _emailController,
                          hint: context.s.emailHint,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: context.s.password,
                          controller: _passwordController,
                          helper: context.s.newPasswordHint,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: Validators.newPassword,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: context.s.confirmPassword,
                          controller: _confirmController,
                          hint: context.s.confirmPasswordHint,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          validator: Validators.confirmPassword(() => _passwordController.text),
                          enabled: !_isLoading,
                        ),
                        const SizedBox(height: 22),
                        FormSectionTitle(
                          context.s.academicProfile,
                          subtitle: context.s.academicProfileHint,
                        ),
                        UniversityField(
                          controller: _universityController,
                          validator: Validators.university,
                        ),
                        gap,
                        AppTextField(
                          label: context.s.programme,
                          controller: _programmeController,
                          hint: context.s.programmeHint,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          maxLength: 150,
                          validator: Validators.programme,
                          enabled: !_isLoading,
                        ),
                        gap,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppDropdownField<int>(
                                label: context.s.yearOfStudy,
                                value: _yearOfStudy,
                                hint: context.s.select,
                                items: [
                                  for (final y in yearsOfStudy)
                                    DropdownMenuItem(value: y, child: Text(context.s.yearN(y))),
                                ],
                                onChanged: _isLoading ? null : (v) => setState(() => _yearOfStudy = v),
                                validator: (v) => v == null ? context.s.requiredField : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppDropdownField<int>(
                                label: context.s.currentSemester,
                                value: _semester,
                                hint: context.s.select,
                                items: [
                                  for (final s in semesters)
                                    DropdownMenuItem(value: s, child: Text(context.s.semesterN(s))),
                                ],
                                onChanged: _isLoading ? null : (v) => setState(() => _semester = v),
                                validator: (v) => v == null ? context.s.requiredField : null,
                              ),
                            ),
                          ],
                        ),
                        gap,
                        AppDropdownField<String>(
                          label: context.s.mainFinancialSource,
                          value: _financialSource,
                          hint: context.s.mainFinancialSourceHint,
                          items: [
                            for (final s in financialSources)
                              DropdownMenuItem(value: s.key, child: Text(s.label)),
                          ],
                          onChanged: _isLoading ? null : (v) => setState(() => _financialSource = v),
                          validator: (v) => v == null ? context.s.chooseFinancialSource : null,
                        ),
                        const SizedBox(height: 16),
                        InfoBox(context.s.privacyPromise),
                        const SizedBox(height: 24),
                        PrimaryButton(label: context.s.createAccount, onPressed: _submit, isLoading: _isLoading),
                        const SizedBox(height: 8),
                        QuietButton(
                          label: '${context.s.alreadyHaveAccount}${context.s.logIn}',
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
