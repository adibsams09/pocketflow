import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../models/semester_plan.dart';
import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/allowance_renewal.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/finance_calculator.dart';
import '../utils/money.dart';
import '../utils/validators.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';

/// Create or edit the active semester plan (Semester Financial Planner).
/// Since 03/12/2026 the money comes from the allowance record (PTPTN is
/// recorded as an allowance with source PTPTN); the plan holds fixed costs
/// and monthly bills. Plans made earlier still show their old money fields
/// so they can be cleared.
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
  late final TextEditingController _internetController;
  late final TextEditingController _utilitiesController;
  late final TextEditingController _phoneController;
  late final TextEditingController _otherMonthlyController;

  /// The plan still has money in the old "Money for this semester" fields.
  late final bool _showLegacyMoney;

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
      text: e?.name ?? (semester == null ? S.current.semesterWord : S.current.semesterN(semester)),
    );
    _allowanceController = money(e?.allowanceCents);
    _ptptnController = money(e?.ptptnScholarshipCents);
    _tuitionController = money(e?.tuitionCents);
    _accommodationController = money(e?.accommodationCents);
    _otherController = money(e?.otherCommitmentsCents);
    _emergencyController = money(e?.emergencySavingsCents);
    _internetController = money(e?.internetMonthlyCents);
    _utilitiesController = money(e?.utilitiesMonthlyCents);
    _phoneController = money(e?.phoneMonthlyCents);
    _otherMonthlyController = money(e?.otherMonthlyCents);
    _showLegacyMoney = e != null && (e.hasPlanFunds || e.otherCommitmentsCents > 0);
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
    _internetController.dispose();
    _utilitiesController.dispose();
    _phoneController.dispose();
    _otherMonthlyController.dispose();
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
      internetMonthlyCents: _cents(_internetController),
      utilitiesMonthlyCents: _cents(_utilitiesController),
      phoneMonthlyCents: _cents(_phoneController),
      otherMonthlyCents: _cents(_otherMonthlyController),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;

    String? dateError;
    if (_startDate == null || _endDate == null) {
      dateError = context.s.chooseSemesterDates;
    } else if (!_endDate!.isAfter(_startDate!)) {
      dateError = context.s.endAfterStart;
    }
    setState(() => _dateError = dateError);
    if (!formOk || dateError != null) return;

    final plan = _currentPlan()!;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<DashboardProvider>().saveSemesterPlan(plan);
      if (!mounted) return;
      showAppSnackBar(context, context.s.semesterPlanSaved);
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
    const gap = SizedBox(height: 16);
    final today = AppDates.today();
    final plan = _currentPlan();
    final allowance = context.watch<DashboardProvider>().data?.allowance;

    Widget money(String label, TextEditingController c, {bool mandatory = false}) => MoneyField(
          label: label,
          controller: c,
          required: mandatory,
          allowZero: mandatory,
          hint: mandatory ? context.s.enterZeroIfNone : null,
          enabled: !_isSaving,
          onChanged: _onAmountChanged,
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? context.s.editSemesterPlan : context.s.planYourSemester),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEditing) ...[
                        Text(context.s.semesterFormInfo, style: mutedText),
                        const SizedBox(height: 16),
                      ],
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 14),
                      ],
                      AppTextField(
                        label: context.s.planName,
                        controller: _nameController,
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
                              label: context.s.semesterStarts,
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
                              label: context.s.semesterEnds,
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
                          padding: const EdgeInsets.only(top: 6),
                          child: FieldError(_dateError!),
                        ),
                      if (_showLegacyMoney) ...[
                        const SizedBox(height: 22),
                        FormSectionTitle(
                          context.s.fromEarlierPlan,
                          subtitle: context.s.earlierPlanSub,
                        ),
                        money(context.s.semesterAllowance, _allowanceController),
                        gap,
                        money(context.s.ptptnOrScholarship, _ptptnController),
                        gap,
                        money(context.s.otherCommitmentsSemester, _otherController),
                      ],
                      const SizedBox(height: 22),
                      FormSectionTitle(
                        context.s.fixedCosts,
                        subtitle: context.s.fixedCostsSub,
                      ),
                      money(context.s.tuitionFees, _tuitionController, mandatory: true),
                      gap,
                      money(context.s.accommodationFees, _accommodationController, mandatory: true),
                      const SizedBox(height: 22),
                      FormSectionTitle(
                        context.s.monthlyBills,
                        subtitle: context.s.monthlyBillsSub,
                      ),
                      money(context.s.internetWifi, _internetController),
                      gap,
                      money(context.s.waterElectricity, _utilitiesController),
                      gap,
                      money(context.s.phoneData, _phoneController),
                      gap,
                      money(context.s.otherMonthlyCosts, _otherMonthlyController),
                      gap,
                      MoreOptions(
                        label: context.s.moreOptionsEmergency,
                        initiallyOpen: (widget.existing?.emergencySavingsCents ?? 0) > 0,
                        children: [money(context.s.emergencySavingsSemester, _emergencyController)],
                      ),
                      const SizedBox(height: 20),
                      _PlanPreview(plan: plan, allowance: allowance),
                      const SizedBox(height: 22),
                      PrimaryButton(label: context.s.saveSemesterPlan, onPressed: _save, isLoading: _isSaving),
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
/// Uses the same calculation as the Semester Overview.
class _PlanPreview extends StatelessWidget {
  final SemesterPlan? plan;
  final AllowancePeriod? allowance;
  const _PlanPreview({required this.plan, required this.allowance});

  @override
  Widget build(BuildContext context) {
    final p = plan;
    if (p == null || !p.endDate.isAfter(p.startDate)) {
      return InfoBox(context.s.chooseDatesForBudget);
    }
    final a = allowance;
    if (a == null && !p.hasPlanFunds) {
      return InfoBox(
        context.s.addAllowanceForPlan,
      );
    }

    final s = calculateSemester(
      plan: p,
      transactions: const [],
      today: p.startDate,
      allowanceMonthlyCents: a == null ? 0 : monthlySpendableCents(a),
      hasAllowanceRecord: a != null,
    );
    final spendable = s.spendableCents;
    final daily = s.plannedDailyCents;
    final negative = spendable < 0;

    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Figure(
            label: context.s.recommendedPerDay,
            value: Money.format(daily),
            size: AppText.figure,
            color: negative ? AppColors.red : AppColors.ink,
          ),
          const SizedBox(height: 12),
          LineItem(context.s.recommendedPerWeek, Money.format(daily * 7)),
          LineItem(context.s.recommendedPerMonth, Money.format(daily * 30)),
          const Divider(height: 24, color: AppColors.fieldBorder),
          LineItem(
              a != null ? context.s.allowanceForDays(s.totalDays) : context.s.moneyInPlan, Money.format(s.totalFundsCents)),
          LineItem(context.s.fixedCosts,
              '−${Money.format(p.tuitionCents + p.accommodationCents + p.otherCommitmentsCents)}'),
          if (p.monthlyBillsCents > 0)
            LineItem(context.s.monthlyBillsTimesSemester, '−${Money.format(p.billsForSemesterCents)}'),
          if (p.emergencySavingsCents > 0)
            LineItem(context.s.emergencySavings, '−${Money.format(p.emergencySavingsCents)}'),
          const Divider(height: 24, color: AppColors.fieldBorder),
          LineItem(context.s.spendableForDays(s.totalDays), Money.format(spendable),
              strong: true, valueColor: negative ? AppColors.red : AppColors.gold),
          if (negative) ...[
            const SizedBox(height: 10),
            NoteBox(context.s.costsMoreThanMoney, kind: NoteKind.error),
          ],
        ],
      ),
    );
  }
}
