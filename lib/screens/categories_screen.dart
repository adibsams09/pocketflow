import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/category_icons.dart';
import '../l10n/app_strings.dart';
import '../models/transaction_category.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/dashboard/dashboard_card.dart';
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

    Widget section(String title, String type, List<TransactionCategory> items) => DashboardCard(
          title: title,
          icon: type == 'expense' ? Icons.remove_circle_outline : Icons.add_circle_outline,
          actionLabel: context.s.add,
          onAction: () => _add(type),
          child: items.isEmpty
              ? Text(context.s.noneYetSystemAvailable,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.gray600))
              : Column(
                  children: [
                    for (final c in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Icon(categoryIcon(c.icon), size: 18, color: AppColors.green700),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(c.name,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            ),
                            if (_busyId == c.id)
                              const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                                ),
                              )
                            else
                              IconButton(
                                tooltip: context.s.delete,
                                onPressed: _busyId == null ? () => _delete(c) : null,
                                icon: const Icon(Icons.delete_outline, color: AppColors.red),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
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
                  section(context.s.expenseCategories, 'expense', expense),
                  const SizedBox(height: 14),
                  section(context.s.incomeCategories, 'income', income),
                  const SizedBox(height: 14),
                  InfoBox(
                    context.s.onlyYourCategories,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
