import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../models/semester_plan.dart';
import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../utils/auto_budget.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// Three-step setup: allowance -> semester (optional) -> suggested budgets.
/// Everything is saved at the end in one go.
class SetupWizardScreen extends StatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  int _step = 0;
  bool _isSaving = false;
  String? _error;

  // Step 1: allowance
  bool _skipAllowance = false;
  String _source = 'family_allowance';
  final _allowanceController = TextEditingController();
  DateTime _received = AppDates.today();
  DateTime _next = AppDates.addOneMonth(AppDates.today());
  bool _autoRenew = true;

  // Step 2: semester
  bool _skipSemester = false;
  DateTime? _semStart;
  DateTime? _semEnd;
  final _internetController = TextEditingController();
  final _utilitiesController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otherMonthlyController = TextEditingController();
  final _tuitionController = TextEditingController();
  final _accommodationController = TextEditingController();

  // Step 3: budgets
  bool _useSuggested = true;
  final _monthlyController = TextEditingController();
  bool _monthlyEdited = false;

  @override
  void dispose() {
    _allowanceController.dispose();
    _internetController.dispose();
    _utilitiesController.dispose();
    _phoneController.dispose();
    _otherMonthlyController.dispose();
    _tuitionController.dispose();
    _accommodationController.dispose();
    _monthlyController.dispose();
    super.dispose();
  }

  int _cents(TextEditingController c) => Money.parseInput(c.text) ?? 0;

  AllowancePeriod? get _allowance {
    if (_skipAllowance) return null;
    final amount = _cents(_allowanceController);
    if (amount <= 0) return null;
    return AllowancePeriod(
      source: _source,
      amountCents: amount,
      receivedDate: _received,
      nextAllowanceDate: _next,
      autoRenew: _autoRenew,
    );
  }

  SemesterPlan? get _plan {
    if (_skipSemester || _semStart == null || _semEnd == null) return null;
    final semester = context.read<ProfileProvider>().profile?.currentSemester;
    return SemesterPlan(
      name: semester == null ? S.current.semesterWord : S.current.semesterN(semester),
      startDate: _semStart!,
      endDate: _semEnd!,
      tuitionCents: _cents(_tuitionController),
      accommodationCents: _cents(_accommodationController),
      internetMonthlyCents: _cents(_internetController),
      utilitiesMonthlyCents: _cents(_utilitiesController),
      phoneMonthlyCents: _cents(_phoneController),
      otherMonthlyCents: _cents(_otherMonthlyController),
    );
  }

  /// Automatic budget preview from the answers so far (Phase 5.1).
  AutoBudgetResult? _autoPreview() => calculateAutoBudget(
        allowance: _allowance,
        plan: _plan,
        goals: const [],
        transactions: const [],
        today: AppDates.today(),
      );

  /// Monthly spending money used for the budget suggestion.
  int _suggestedMonthly() => _autoPreview()?.spendableCents ?? 0;

  int get _monthly => _cents(_monthlyController);

  void _next1() {
    if (!_skipAllowance) {
      final amount = Money.parseInput(_allowanceController.text);
      if (amount == null || amount == 0) {
        setState(() => _error = context.s.enterAllowanceOrSkip);
        return;
      }
      if (!_next.isAfter(_received)) {
        setState(() => _error = context.s.nextAllowanceAfterReceived);
        return;
      }
    }
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  void _next2() {
    if (!_skipSemester) {
      if (_semStart == null || _semEnd == null) {
        setState(() => _error = context.s.chooseSemesterDatesOrSkip);
        return;
      }
      if (!_semEnd!.isAfter(_semStart!)) {
        setState(() => _error = context.s.endAfterStart);
        return;
      }
      // Fixed costs are required (0 is accepted when there is none).
      if (Money.parseInput(_tuitionController.text) == null ||
          Money.parseInput(_accommodationController.text) == null) {
        setState(() => _error = context.s.enterFeesOrSkip);
        return;
      }
    }
    if (!_monthlyEdited) {
      final m = _suggestedMonthly();
      _monthlyController.text = m > 0 ? Money.toInputText(m ~/ 100 * 100) : '';
    }
    setState(() {
      _error = null;
      _step = 2;
    });
  }

  Future<void> _finish() async {
    final monthly = _monthly;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      // Automatic: no budget is passed; the reload creates and maintains the
      // overall budget. Manual: one overall budget from the entered amount.
      await context.read<DashboardProvider>().completeSetup(
            allowance: _allowance,
            plan: _plan,
            autoBudget: _useSuggested,
            overallBudgetCents: !_useSuggested && monthly > 0 ? monthly : null,
          );
      if (!mounted) return;
      showAppSnackBar(context, context.s.allSet);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = [context.s.yourAllowance, context.s.yourSemester, context.s.yourMonthlyBudget];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.setUpStep(_step + 1)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: i <= _step ? AppColors.green600 : AppColors.gray200,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(titles[_step],
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 14),
                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 12),
                    ],
                    if (_step == 0) _allowanceStep(),
                    if (_step == 1) _semesterStep(),
                    if (_step == 2) _budgetStep(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _allowanceStep() {
    final today = AppDates.today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBox(
          context.s.wizardAllowanceInfo,
        ),
        const SizedBox(height: 14),
        AppDropdownField<String>(
          label: context.s.mainSource,
          value: _source,
          icon: Icons.account_balance_wallet_outlined,
          items: [for (final s in financialSources) DropdownMenuItem(value: s.key, child: Text(s.label))],
          onChanged: (v) => setState(() => _source = v ?? _source),
        ),
        const SizedBox(height: 14),
        MoneyField(label: context.s.amount, controller: _allowanceController, required: false),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppDateField(
                label: context.s.receivedOn,
                value: _received,
                firstDate: DateTime(today.year - 1),
                lastDate: today,
                onChanged: (d) => setState(() => _received = d),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppDateField(
                label: context.s.nextAllowance,
                value: _next,
                firstDate: DateTime(today.year - 1),
                lastDate: DateTime(today.year + 2),
                onChanged: (d) => setState(() => _next = d),
              ),
            ),
          ],
        ),
        SwitchListTile(
          value: _autoRenew,
          onChanged: (v) => setState(() => _autoRenew = v),
          contentPadding: EdgeInsets.zero,
          title: Text(context.s.repeatAutomatically,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
          subtitle: Text(context.s.createNextAllowance,
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: context.s.next, onPressed: () {
          _skipAllowance = false;
          _next1();
        }),
        TextButton(
          onPressed: () {
            _skipAllowance = true;
            _next1();
          },
          child: Text(context.s.noAllowance, style: const TextStyle(color: AppColors.gray700)),
        ),
      ],
    );
  }

  Widget _semesterStep() {
    final today = AppDates.today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBox(context.s.wizardSemesterInfo),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppDateField(
                label: context.s.semesterStarts,
                value: _semStart,
                firstDate: DateTime(today.year - 1),
                lastDate: DateTime(today.year + 2),
                onChanged: (d) => setState(() => _semStart = d),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppDateField(
                label: context.s.semesterEnds,
                value: _semEnd,
                firstDate: DateTime(today.year - 1),
                lastDate: DateTime(today.year + 3),
                onChanged: (d) => setState(() => _semEnd = d),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FormSectionTitle(context.s.fixedCosts, subtitle: context.s.fixedCostsSub),
        MoneyField(
          label: context.s.tuitionFees,
          controller: _tuitionController,
          allowZero: true,
          hint: context.s.enterZeroIfNone,
        ),
        const SizedBox(height: 14),
        MoneyField(
          label: context.s.accommodationFees,
          controller: _accommodationController,
          allowZero: true,
          hint: context.s.enterZeroIfNone,
        ),
        const SizedBox(height: 18),
        FormSectionTitle(context.s.monthlyBills, subtitle: context.s.optionalPerMonth),
        MoneyField(label: context.s.internetWifi, controller: _internetController, required: false),
        const SizedBox(height: 14),
        MoneyField(label: context.s.waterElectricity, controller: _utilitiesController, required: false),
        const SizedBox(height: 14),
        MoneyField(label: context.s.phoneData, controller: _phoneController, required: false),
        const SizedBox(height: 14),
        MoneyField(label: context.s.otherMonthlyCosts, controller: _otherMonthlyController, required: false),
        const SizedBox(height: 18),
        PrimaryButton(label: context.s.next, onPressed: () {
          _skipSemester = false;
          _next2();
        }),
        TextButton(
          onPressed: () {
            _skipSemester = true;
            _next2();
          },
          child: Text(context.s.skipForNow, style: const TextStyle(color: AppColors.gray700)),
        ),
        TextButton(
          onPressed: () => setState(() {
            _error = null;
            _step = 0;
          }),
          child: Text(context.s.back, style: const TextStyle(color: AppColors.gray600)),
        ),
      ],
    );
  }

  Widget _budgetStep() {
    final monthly = _monthly;
    final preview = _autoPreview();
    final autoAmount = preview?.spendableCents ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          value: _useSuggested,
          onChanged: (v) => setState(() => _useSuggested = v),
          contentPadding: EdgeInsets.zero,
          title: Text(context.s.setBudgetAutomatically,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
          subtitle: Text(
              context.s.autoBudgetRecommended,
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
        ),
        const SizedBox(height: 6),
        if (_useSuggested)
          InfoBox(autoAmount > 0
              ? context.s.wizardBudgetPreview(Money.format(autoAmount, withDecimals: false),
                  Money.format(preview!.savingsCents, withDecimals: false))
              : context.s.wizardBudgetNeedsData)
        else
          MoneyField(
            label: context.s.spendingMoneyPerMonth,
            controller: _monthlyController,
            required: false,
            onChanged: (_) => setState(() => _monthlyEdited = true),
          ),
        const SizedBox(height: 10),
        if (!_useSuggested && monthly == 0)
          Text(context.s.enterSpendingOrLater,
              style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
        const SizedBox(height: 18),
        PrimaryButton(label: context.s.finish, onPressed: _finish, isLoading: _isSaving),
        TextButton(
          onPressed: _isSaving
              ? null
              : () => setState(() {
                    _error = null;
                    _step = 1;
                  }),
          child: Text(context.s.back, style: const TextStyle(color: AppColors.gray600)),
        ),
      ],
    );
  }
}
