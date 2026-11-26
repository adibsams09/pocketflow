import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/semester_plan.dart';
import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Create or edit the active semester plan (Semester Financial Planner).
class SemesterPlanFormScreen extends StatefulWidget {
  final SemesterPlan? existing;
  const SemesterPlanFormScreen({super.key, this.existing});

  @override
  State<SemesterPlanFormScreen> createState() => _SemesterPlanFormScreenState();
}

class _SemesterPlanFormScreenState extends State<SemesterPlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _allowanceController;
  late final TextEditingController _ptptnController;
  late final TextEditingController _tuitionController;
  late final TextEditingController _accommodationController;
  late final TextEditingController _otherController;
  late final TextEditingController _emergencyController;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _isSaving = false;
  String? _errorMessage;
  String? _dateError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final semester = context.read<ProfileProvider>().profile?.currentSemester;
    TextEditingController money(int? cents) =>
        TextEditingController(text: cents == null ? '' : Money.toInputText(cents));

    _nameController = TextEditingController(
      text: e?.name ?? (semester == null ? 'Semester' : 'Semester $semester'),
    );
    _allowanceController = money(e?.allowanceCents);
    _ptptnController = money(e?.ptptnScholarshipCents);
    _tuitionController = money(e?.tuitionCents);
    _accommodationController = money(e?.accommodationCents);
    _otherController = money(e?.otherCommitmentsCents);
    _emergencyController = money(e?.emergencySavingsCents);
    _startDate = e?.startDate;
    _endDate = e?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _allowanceController.dispose();
    _ptptnController.dispose();
    _tuitionController.dispose();
    _accommodationController.dispose();
    _otherController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  int _cents(TextEditingController c) => Money.parseInput(c.text) ?? 0;

  /// Builds a plan from the current form values (used for preview + save).
  SemesterPlan? _currentPlan() {
    if (_startDate == null || _endDate == null) return null;
    return SemesterPlan(
      id: widget.existing?.id,
      name: _nameController.text,
      startDate: _startDate!,
      endDate: _endDate!,
      allowanceCents: _cents(_allowanceController),
      ptptnScholarshipCents: _cents(_ptptnController),
      tuitionCents: _cents(_tuitionController),
      accommodationCents: _cents(_accommodationController),
      otherCommitmentsCents: _cents(_otherController),
      emergencySavingsCents: _cents(_emergencyController),
      isActive: true,
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;

    String? dateError;
    if (_startDate == null || _endDate == null) {
      dateError = 'Please choose the semester start and end dates.';
    } else if (!_endDate!.isAfter(_startDate!)) {
      dateError = 'The end date must be after the start date.';
    }
    setState(() => _dateError = dateError);
    if (!formOk || dateError != null) return;

    final plan = _currentPlan()!;
    if (plan.allowanceCents + plan.ptptnScholarshipCents == 0) {
      setState(() => _errorMessage = 'Enter your semester allowance or PTPTN / scholarship amount.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().saveSemesterPlan(plan);
      if (!mounted) return;
      showAppSnackBar(context, 'Semester plan saved.');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _onAmountChanged(String _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final today = AppDates.today();
    final plan = _currentPlan();

    Widget money(String label, TextEditingController c) => MoneyField(
          label: label,
          controller: c,
          required: false,
          enabled: !_isSaving,
          onChanged: _onAmountChanged,
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? 'Edit semester plan' : 'Plan your semester'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEditing) ...[
                        const InfoBox(
                          'Enter the money you expect for this semester and your fixed costs. '
                          'MyBudget spreads the rest across the semester.',
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 14),
                      ],
                      AppTextField(
                        label: 'Plan name',
                        controller: _nameController,
                        icon: Icons.school_outlined,
                        maxLength: 60,
                        enabled: !_isSaving,
                        validator: (v) => Validators.requiredField(v, 'a name', max: 60),
                      ),
                      gap,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppDateField(
                              label: 'Semester starts',
                              value: _startDate,
                              firstDate: DateTime(today.year - 2),
                              lastDate: DateTime(today.year + 2),
                              enabled: !_isSaving,
                              onChanged: (d) => setState(() => _startDate = d),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppDateField(
                              label: 'Semester ends',
                              value: _endDate,
                              firstDate: DateTime(today.year - 2),
                              lastDate: DateTime(today.year + 3),
                              enabled: !_isSaving,
                              onChanged: (d) => setState(() => _endDate = d),
                            ),
                          ),
                        ],
                      ),
                      if (_dateError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 12),
                          child: Text(_dateError!, style: const TextStyle(fontSize: 11.5, color: AppColors.red)),
                        ),
                      const SizedBox(height: 22),
                      const FormSectionTitle('Money for this semester'),
                      money('Semester allowance (family, savings, part-time)', _allowanceController),
                      gap,
                      money('PTPTN or scholarship', _ptptnController),
                      const SizedBox(height: 22),
                      const FormSectionTitle(
                        'Fixed costs and savings',
                        subtitle: 'These are set aside before daily spending.',
                      ),
                      money('Tuition fees', _tuitionController),
                      gap,
                      money('College / hostel / rental fees', _accommodationController),
                      gap,
                      money('Other compulsory commitments', _otherController),
                      gap,
                      money('Emergency savings', _emergencyController),
                      const SizedBox(height: 20),
                      _PlanPreview(plan: plan),
                      const SizedBox(height: 22),
                      PrimaryButton(label: 'Save semester plan', onPressed: _save, isLoading: _isSaving),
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

/// Live preview of the planner calculation while the student types.
class _PlanPreview extends StatelessWidget {
  final SemesterPlan? plan;
  const _PlanPreview({required this.plan});

  @override
  Widget build(BuildContext context) {
    final p = plan;
    if (p == null || !p.endDate.isAfter(p.startDate)) {
      return const InfoBox('Choose the start and end dates to see your daily budget.');
    }

    final spendable = semesterSpendableCents(p);
    final totalDays = AppDates.daysBetween(p.startDate, p.endDate) + 1;
    final daily = spendable > 0 ? Money.divide(spendable, totalDays) : 0;
    final negative = spendable < 0;

    Widget line(String label, String value, {bool bold = false, Color? color}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.green100)),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: bold ? 15 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color ?? AppColors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.primaryGradient),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('YOUR SEMESTER BUDGET',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6)),
          const SizedBox(height: 12),
          line('Total funds', Money.format(p.allowanceCents + p.ptptnScholarshipCents)),
          line('Fixed costs',
              '-${Money.format(p.tuitionCents + p.accommodationCents + p.otherCommitmentsCents)}'),
          line('Emergency savings', '-${Money.format(p.emergencySavingsCents)}'),
          const Divider(color: AppColors.white20, height: 16),
          line('Spendable for $totalDays days', Money.format(spendable),
              bold: true, color: negative ? const Color(0xFFFFB4B2) : AppColors.lime),
          line('Recommended per month', Money.format(daily * 30)),
          line('Recommended per week', Money.format(daily * 7)),
          line('Recommended per day', Money.format(daily), bold: true),
          if (negative)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Your fixed costs are more than your funds. Review the amounts above.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFFFB4B2), fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}
