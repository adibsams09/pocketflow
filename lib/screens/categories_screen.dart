import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/design_a.dart';
import '../widgets/form_fields.dart';
import 'category_form_sheet.dart';

/// The student's own categories: add new ones or delete unused ones.
/// System categories cannot be changed.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String? _busyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DashboardProvider>().ensureCategories();
    });
  }

  Future<void> _add(String type) async {
    final created = await showCategoryFormSheet(context, type: type);
    if (created != null && mounted) showAppSnackBar(context, context.s.categoryAdded(created.name));
  }

  Future<void> _delete(TransactionCategory c) async {
    final ok = await showConfirmDialog(
      context,
      title: context.s.deleteNamedQ(c.name),
      message: context.s.deleteCategoryMessage,
      confirmLabel: context.s.delete,
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busyId = c.id);
    try {
      final deleted = await context.read<DashboardProvider>().deleteCustomCategory(c.id);
      if (!mounted) return;
      showAppSnackBar(
        context,
        deleted
            ? context.s.categoryDeleted(c.name)
            : context.s.categoryStillUsed(c.name),
        isError: !deleted,
      );
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<DashboardProvider>().categories;
    final expense = all.where((c) => c.isCustom && c.isExpense).toList();
    final income = all.where((c) => c.isCustom && c.isIncome).toList();

    Widget section(String title, String type, List<TransactionCategory> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(title, actionLabel: context.s.add, onAction: () => _add(type)),
            const SizedBox(height: 4),
            if (items.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                child: Text(context.s.noneYetSystemAvailable, style: mutedText),
              )
            else
              for (final c in items)
                NavRow(
                  icon: categoryIcon(c.icon),
                  iconColor: c.isIncome ? AppColors.teal : AppColors.gold,
                  title: c.name,
                  subtitle: c.isIncome ? null : (c.isEssential ? context.s.needs : context.s.wants),
                  trailing: _busyId == c.id
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red)),
                        )
                      : IconButton(
                          tooltip: context.s.delete,
                          onPressed: _busyId == null ? () => _delete(c) : null,
                          icon: const Icon(Icons.delete_outline, size: 22, color: AppColors.red),
                        ),
                ),
          ],
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(context.s.myCategories),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  Text(context.s.onlyYourCategories, style: mutedText),
                  const SizedBox(height: 14),
                  section(context.s.expenseCategories, 'expense', expense),
                  const SizedBox(height: 18),
                  section(context.s.incomeCategories, 'income', income),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
