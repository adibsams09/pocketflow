import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Lets the student update their name and academic information.
class EditProfileScreen extends StatefulWidget {
  final StudentProfile profile;
  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _universityController;
  late final TextEditingController _programmeController;

  late int? _yearOfStudy;
  late int? _semester;
  late String? _financialSource;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameController = TextEditingController(text: p.fullName);
    _emailController = TextEditingController(text: p.email);
    // Leave the field empty if the database placeholder is stored.
    _universityController = TextEditingController(
      text: p.university == StudentProfile.notSet ? '' : p.university,
    );
    _programmeController = TextEditingController(
      text: p.programme == StudentProfile.notSet ? '' : p.programme,
    );
    // Only pre-select values that exist in the dropdown lists.
    _yearOfStudy = yearsOfStudy.contains(p.yearOfStudy) ? p.yearOfStudy : null;
    _semester = semesters.contains(p.currentSemester) ? p.currentSemester : null;
    _financialSource = financialSources.any((s) => s.key == p.mainFinancialSource)
        ? p.mainFinancialSource
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _universityController.dispose();
    _programmeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final updated = widget.profile.copyWith(
      fullName: _nameController.text.trim(),
      university: _universityController.text.trim(),
      programme: _programmeController.text.trim(),
      yearOfStudy: _yearOfStudy,
      currentSemester: _semester,
      mainFinancialSource: _financialSource,
    );

    try {
      await context.read<ProfileProvider>().save(updated);
      if (!mounted) return;
      showAppSnackBar(context, context.s.profileUpdated);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
            ScreenHeader(context.s.editStudentProfile),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 14),
                      ],
                      FormSectionTitle(context.s.personal),
                      AppTextField(
                        label: context.s.fullName,
                        controller: _nameController,
                        icon: Icons.person_outline,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        maxLength: 100,
                        validator: Validators.fullName,
                        enabled: !_isSaving,
                      ),
                      gap,
                      AppTextField(
                        label: context.s.emailCannotChange,
                        controller: _emailController,
                        icon: Icons.mail_outline,
                        enabled: false,
                      ),
                      const SizedBox(height: 22),
                      FormSectionTitle(context.s.academic),
                      UniversityField(
                        controller: _universityController,
                        validator: Validators.university,
                      ),
                      gap,
                      AppTextField(
                        label: context.s.programme,
                        controller: _programmeController,
                        icon: Icons.menu_book_outlined,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 150,
                        validator: Validators.programme,
                        enabled: !_isSaving,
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
                              onChanged: _isSaving ? null : (v) => setState(() => _yearOfStudy = v),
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
                              onChanged: _isSaving ? null : (v) => setState(() => _semester = v),
                              validator: (v) => v == null ? context.s.requiredField : null,
                            ),
                          ),
                        ],
                      ),
                      gap,
                      AppDropdownField<String>(
                        label: context.s.mainFinancialSource,
                        value: _financialSource,
                        hint: context.s.select,
                        icon: Icons.account_balance_wallet_outlined,
                        items: [
                          for (final s in financialSources)
                            DropdownMenuItem(value: s.key, child: Text(s.label)),
                        ],
                        onChanged: _isSaving ? null : (v) => setState(() => _financialSource = v),
                        validator: (v) => v == null ? context.s.chooseFinancialSource : null,
                      ),
                      const SizedBox(height: 26),
                      PrimaryButton(label: context.s.saveChanges, onPressed: _save, isLoading: _isSaving),
                    ],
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
