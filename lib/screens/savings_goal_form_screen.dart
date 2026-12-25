import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/savings_templates.dart';
import '../l10n/app_strings.dart';
import '../models/savings_goal.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../utils/money.dart';
import '../utils/validators.dart';
import '../widgets/form_fields.dart';

/// Create a savings goal (optionally from a student template), or edit one.
class SavingsGoalFormScreen extends StatefulWidget {
  final String? initialTemplateKey;
  final SavingsGoal? existing;
  const SavingsGoalFormScreen({super.key, this.initialTemplateKey, this.existing});

  @override
  State<SavingsGoalFormScreen> createState() => _SavingsGoalFormScreenState();
}

class _SavingsGoalFormScreenState extends State<SavingsGoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  String? _templateKey;
  DateTime? _targetDate;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameController.text = e.name;
      _targetController.text = Money.toInputText(e.targetCents);
      _templateKey = e.templateKey;
      _targetDate = e.targetDate;
    } else if (widget.initialTemplateKey != null) {
      _applyTemplate(widget.initialTemplateKey!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _applyTemplate(String key) {
    final template = savingsTemplates.firstWhere((t) => t.key == key);
    _templateKey = key;
    _nameController.text = template.name;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Keep the template only if the name was not changed to something else.
    final name = _nameController.text.trim();
    String? templateKey = _templateKey;
    if (templateKey != null && !_isEditing) {
      final matches = savingsTemplates.where((t) => t.key == templateKey);
      if (matches.isEmpty || matches.first.name != name) templateKey = null;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final provider = context.read<DashboardProvider>();
      final target = Money.parseInput(_targetController.text)!;
      if (_isEditing) {
        await provider.updateSavingsGoal(
          goal: widget.existing!,
          name: name,
          targetCents: target,
          targetDate: _targetDate,
        );
      } else {
        await provider.createSavingsGoal(
          name: name,
          templateKey: templateKey,
          targetCents: target,
          targetDate: _targetDate,
        );
      }
      if (!mounted) return;
      showAppSnackBar(context, _isEditing ? context.s.goalUpdated : context.s.goalCreated);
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
    final today = AppDates.today();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(_isEditing ? context.s.editSavingsGoal : context.s.newSavingsGoal),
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
                      if (!_isEditing) ...[
                      FormSectionTitle(context.s.popularGoals, subtitle: context.s.popularGoalsSub),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in savingsTemplates)
                            ChoiceChip(
                              avatar: Icon(t.icon, size: 16,
                                  color: _templateKey == t.key ? AppColors.onPrimary : AppColors.green700),
                              label: Text(t.name),
                              selected: _templateKey == t.key,
                              showCheckmark: false,
                              selectedColor: AppColors.green700,
                              backgroundColor: AppColors.surface,
                              side: BorderSide(color: _templateKey == t.key ? AppColors.green700 : AppColors.gray300),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _templateKey == t.key ? AppColors.onPrimary : AppColors.ink,
                              ),
                              onSelected: _isSaving ? null : (_) => setState(() => _applyTemplate(t.key)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      ],
                      AppTextField(
                        label: context.s.goalName,
                        controller: _nameController,
                        hint: context.s.goalNameExample,
                        icon: Icons.flag_outlined,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.words,
                        enabled: !_isSaving,
                        validator: (v) => Validators.requiredField(v, 'a goal name', max: 60),
                      ),
                      const SizedBox(height: 14),
                      MoneyField(label: context.s.targetAmount, controller: _targetController, enabled: !_isSaving),
                      const SizedBox(height: 14),
                      AppDateField(
                        label: context.s.targetDateOptional,
                        value: _targetDate,
                        placeholder: context.s.noTargetDate,
                        firstDate: today.add(const Duration(days: 1)),
                        lastDate: DateTime(today.year + 10),
                        enabled: !_isSaving,
                        onChanged: (d) => setState(() => _targetDate = d),
                      ),
                      if (_targetDate != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _isSaving ? null : () => setState(() => _targetDate = null),
                            child: Text(context.s.removeTargetDate, style: const TextStyle(color: AppColors.green700)),
                          ),
                        ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                          label: _isEditing ? context.s.saveChanges : context.s.createGoal, onPressed: _save, isLoading: _isSaving),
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
