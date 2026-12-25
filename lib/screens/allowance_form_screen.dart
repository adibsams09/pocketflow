import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_strings.dart';
import '../models/allowance_period.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../widgets/form_fields.dart';

/// Set up or edit the student's current allowance (Smart Allowance Tracker).
class AllowanceFormScreen extends StatefulWidget {
  /// Existing allowance to edit, or null to record a new one.
  final AllowancePeriod? existing;
  const AllowanceFormScreen({super.key, this.existing});

  @override
  State<AllowanceFormScreen> createState() => _AllowanceFormScreenState();
}

class _AllowanceFormScreenState extends State<AllowanceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _commitmentsController;
  late final TextEditingController _reservedController;
  late final TextEditingController _noteController;

  late String? _source;
  late DateTime _receivedDate;
  late DateTime _nextDate;
  bool _recordAsIncome = true;
  late bool _autoRenew = widget.existing?.autoRenew ?? true;

  bool _isSaving = false;
  String? _errorMessage;
  String? _dateError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amountController = TextEditingController(text: e == null ? '' : Money.toInputText(e.amountCents));
    _commitmentsController =
        TextEditingController(text: e == null ? '' : Money.toInputText(e.commitmentsCents));
    _reservedController =
        TextEditingController(text: e == null ? '' : Money.toInputText(e.reservedSavingsCents));
    _noteController = TextEditingController(text: e?.note ?? '');
    _source = e?.source;
    _receivedDate = e?.receivedDate ?? AppDates.today();
    _nextDate = e?.nextAllowanceDate ?? AppDates.addOneMonth(AppDates.today());
  }

  @override
  void dispose() {
    _amountController.dispose();
    _commitmentsController.dispose();
    _reservedController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int _cents(TextEditingController c) => Money.parseInput(c.text) ?? 0;

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;

    String? dateError;
    if (!_nextDate.isAfter(_receivedDate)) {
      dateError = context.s.nextAllowanceAfterReceived;
    }
    setState(() => _dateError = dateError);
    if (!formOk || dateError != null) return;

    final amount = _cents(_amountController);
    final commitments = _cents(_commitmentsController);
    final reserved = _cents(_reservedController);
    if (commitments + reserved > amount) {
      setState(() => _errorMessage = context.s.commitmentsTooMuch);
      return;
    }

    final period = AllowancePeriod(
      id: widget.existing?.id,
      source: _source!,
      amountCents: amount,
      receivedDate: _receivedDate,
      nextAllowanceDate: _nextDate,
      commitmentsCents: commitments,
      reservedSavingsCents: reserved,
      note: _noteController.text,
      incomeTransactionId: widget.existing?.incomeTransactionId,
      autoRenew: _autoRenew,
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context
          .read<DashboardProvider>()
          .saveAllowance(period, recordAsIncome: !_isEditing && _recordAsIncome);
      if (!mounted) return;
      showAppSnackBar(context, context.s.allowanceSaved);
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
    final today = AppDates.today();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? context.s.editAllowance : context.s.setUpAllowance),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InfoBox(
                        context.s.allowanceFormInfo,
                      ),
                      const SizedBox(height: 16),
                      if (_errorMessage != null) ...[
                        ErrorBanner(_errorMessage!),
                        const SizedBox(height: 14),
                      ],
                      AppDropdownField<String>(
                        label: context.s.allowanceSource,
                        value: _source,
                        hint: context.s.selectSource,
                        icon: Icons.account_balance_wallet_outlined,
                        items: [
                          for (final s in financialSources)
                            DropdownMenuItem(value: s.key, child: Text(s.label)),
                        ],
                        onChanged: _isSaving ? null : (v) => setState(() => _source = v),
                        validator: (v) => v == null ? context.s.chooseSource : null,
                      ),
                      gap,
                      MoneyField(label: context.s.amountReceived, controller: _amountController, enabled: !_isSaving),
                      gap,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppDateField(
                              label: context.s.receivedOn,
                              value: _receivedDate,
                              firstDate: DateTime(today.year - 2),
                              lastDate: today,
                              enabled: !_isSaving,
                              onChanged: (d) => setState(() => _receivedDate = d),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppDateField(
                              label: context.s.nextAllowance,
                              value: _nextDate,
                              firstDate: DateTime(today.year - 2),
                              lastDate: DateTime(today.year + 2),
                              enabled: !_isSaving,
                              onChanged: (d) => setState(() => _nextDate = d),
                            ),
                          ),
                        ],
                      ),
                      if (_dateError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 12),
                          child: Text(_dateError!, style: const TextStyle(fontSize: 11.5, color: AppColors.red)),
                        ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        value: _autoRenew,
                        onChanged: _isSaving ? null : (v) => setState(() => _autoRenew = v),
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.s.repeatAutomatically,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        subtitle: Text(
                          context.s.repeatAutomaticallySub,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
                        ),
                      ),
                      Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: EdgeInsets.zero,
                          maintainState: true,
                          initiallyExpanded: (widget.existing?.commitmentsCents ?? 0) > 0 ||
                              (widget.existing?.reservedSavingsCents ?? 0) > 0 ||
                              (widget.existing?.note ?? '').isNotEmpty,
                          title: Text(context.s.moreOptionsAllowance,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.green700)),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(context.s.moneyNotForDaily,
                                  style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
                            ),
                            MoneyField(
                              label: context.s.compulsoryCommitments,
                              controller: _commitmentsController,
                              required: false,
                              enabled: !_isSaving,
                            ),
                            gap,
                            MoneyField(
                              label: context.s.reservedSavings,
                              controller: _reservedController,
                              required: false,
                              enabled: !_isSaving,
                            ),
                            gap,
                            AppTextField(
                              label: context.s.note,
                              controller: _noteController,
                              hint: context.s.optional,
                              icon: Icons.edit_note_outlined,
                              maxLength: 300,
                              enabled: !_isSaving,
                            ),
                          ],
                        ),
                      ),
                      if (!_isEditing) ...[
                        const SizedBox(height: 10),
                        SwitchListTile(
                          value: _recordAsIncome,
                          onChanged: _isSaving ? null : (v) => setState(() => _recordAsIncome = v),
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            context.s.alsoRecordAsIncome,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                          ),
                          subtitle: Text(
                            context.s.alsoRecordAsIncomeSub,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      PrimaryButton(label: context.s.saveAllowance, onPressed: _save, isLoading: _isSaving),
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
