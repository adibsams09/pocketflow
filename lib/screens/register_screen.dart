import 'package:flutter/material.dart';

import '../constants/student_options.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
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
  final _authService = AuthService();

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
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Verify your email', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Text(
            'We sent a confirmation link to $email. Open it to activate your account, then log in.',
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Go to login', style: TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
            ),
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
    const gap = SizedBox(height: 14);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader('Create student account'),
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
                          const SizedBox(height: 14),
                        ],
                        const FormSectionTitle('Account details'),
                        AppTextField(
                          label: 'Full name',
                          controller: _nameController,
                          hint: 'e.g. Nur Aisyah binti Ahmad',
                          icon: Icons.person_outline,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          maxLength: 100,
                          validator: Validators.fullName,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: 'Email',
                          controller: _emailController,
                          hint: 'name@student.edu.my',
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: 'Password',
                          controller: _passwordController,
                          hint: 'At least 8 characters, letters and numbers',
                          icon: Icons.lock_outline,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: Validators.newPassword,
                          enabled: !_isLoading,
                        ),
                        gap,
                        AppTextField(
                          label: 'Confirm password',
                          controller: _confirmController,
                          hint: 'Type your password again',
                          icon: Icons.lock_outline,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          validator: Validators.confirmPassword(() => _passwordController.text),
                          enabled: !_isLoading,
                        ),
                        const SizedBox(height: 22),
                        const FormSectionTitle(
                          'Academic profile',
                          subtitle: 'Used to plan your budget around your semester.',
                        ),
                        UniversityField(
                          controller: _universityController,
                          validator: Validators.university,
                        ),
                        gap,
                        AppTextField(
                          label: 'Programme of study',
                          controller: _programmeController,
                          hint: 'e.g. Bachelor of Education (IT)',
                          icon: Icons.menu_book_outlined,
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
                                label: 'Year of study',
                                value: _yearOfStudy,
                                hint: 'Select',
                                items: [
                                  for (final y in yearsOfStudy)
                                    DropdownMenuItem(value: y, child: Text('Year $y')),
                                ],
                                onChanged: _isLoading ? null : (v) => setState(() => _yearOfStudy = v),
                                validator: (v) => v == null ? 'Required' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppDropdownField<int>(
                                label: 'Current semester',
                                value: _semester,
                                hint: 'Select',
                                items: [
                                  for (final s in semesters)
                                    DropdownMenuItem(value: s, child: Text('Semester $s')),
                                ],
                                onChanged: _isLoading ? null : (v) => setState(() => _semester = v),
                                validator: (v) => v == null ? 'Required' : null,
                              ),
                            ),
                          ],
                        ),
                        gap,
                        AppDropdownField<String>(
                          label: 'Main financial source',
                          value: _financialSource,
                          hint: 'Where does most of your money come from?',
                          icon: Icons.account_balance_wallet_outlined,
                          items: [
                            for (final s in financialSources)
                              DropdownMenuItem(value: s.key, child: Text(s.label)),
                          ],
                          onChanged: _isLoading ? null : (v) => setState(() => _financialSource = v),
                          validator: (v) => v == null ? 'Please choose your main financial source.' : null,
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.limeBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.verified_user_outlined, size: 18, color: AppColors.green800),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'We never ask for your IC number, matric number or bank details. '
                                  'Your financial records are visible only to you.',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.green900, height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        PrimaryButton(label: 'Create account', onPressed: _submit, isLoading: _isLoading),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Already have an account? ', style: TextStyle(fontSize: 13, color: AppColors.gray600)),
                            GestureDetector(
                              onTap: _isLoading
                                  ? null
                                  : () => Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                                      ),
                              child: const Text(
                                'Log in',
                                style: TextStyle(fontSize: 13, color: AppColors.green700, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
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
