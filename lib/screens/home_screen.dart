import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../utils/budget_calculator.dart';
import '../utils/finance_calculator.dart';
import '../widgets/dashboard/learn_card.dart';
import '../widgets/dashboard/recent_transactions_card.dart';
import '../widgets/dashboard/semester_overview_card.dart';
import '../widgets/dashboard/semester_ring_hero.dart';
import '../widgets/dashboard/survival_mode_banner.dart';
import '../widgets/form_fields.dart';
import '../widgets/profile_avatar.dart';
import 'article_screen.dart';
import 'notifications_screen.dart';
import 'quick_add_sheet.dart';
import 'learn_screen.dart';
import 'semester_detail_screen.dart';
import 'semester_plan_form_screen.dart';
import 'setup_wizard_screen.dart';
import 'shared_expense_screen.dart';
import 'survival_detail_screen.dart';
import 'transaction_form_screen.dart';

/// Student Financial Dashboard. Every number here comes from Supabase.
class HomeScreen extends StatelessWidget {
  final void Function(int) onGoToTab;
  const HomeScreen({super.key, required this.onGoToTab});

  static String _greeting(S s) {
    final hour = DateTime.now().hour;
    if (hour < 12) return s.goodMorning;
    if (hour < 18) return s.goodAfternoon;
    return s.goodEvening;
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// The "+" button: one place to add anything.
  void _openAddMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        void go(VoidCallback action) {
          Navigator.of(sheetContext).pop();
          action();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AddOption(
                  icon: Icons.remove_circle_outline,
                  color: AppColors.red,
                  title: context.s.addExpense,
                  subtitle: context.s.addExpenseHint,
                  onTap: () => go(() => showQuickAddSheet(context)),
                ),
                _AddOption(
                  icon: Icons.add_circle_outline,
                  color: AppColors.green700,
                  title: context.s.addIncome,
                  subtitle: context.s.addIncomeHint,
                  onTap: () => go(() => showQuickAddSheet(context, isExpense: false)),
                ),
                _AddOption(
                  icon: Icons.call_split,
                  color: AppColors.green800,
                  title: context.s.splitBill,
                  subtitle: context.s.splitBillHint,
                  onTap: () => go(() => _push(context, const SharedExpenseScreen())),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final profile = profileProvider.profile;
    final data = dashboard.data;
    // The semester plan is the main card at the top while the semester runs.
    final showHero = data != null &&
        data.semesterPlan != null &&
        data.semesterSummary != null &&
        data.semesterSummary!.status != SemesterStatus.ended;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.onPrimary,
              tooltip: context.s.add,
              onPressed: () => _openAddMenu(context),
              icon: const Icon(Icons.add, size: 24),
              label: Text(context.s.add, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.green700,
          onRefresh: () async {
            await Future.wait([dashboard.refresh(), profileProvider.refresh()]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              _Header(
                greeting: _greeting(context.s),
                profile: profile,
                unreadCount: data?.unreadCount ?? 0,
                onProfileTap: () => onGoToTab(4),
                onBellTap: () => _push(context, const NotificationsScreen()),
              ),
              const SizedBox(height: 16),
              if (data == null) ...[
                if (dashboard.error != null)
                  _LoadError(message: dashboard.error!, onRetry: dashboard.refresh)
                else
                  const _LoadingPlaceholder(),
              ] else ...[
                if (dashboard.error != null) ...[
                  ErrorBanner(context.s.couldNotRefresh('${dashboard.error}')),
                  const SizedBox(height: 12),
                ],
                if (data.needsSetup) ...[
                  _SetupCard(onTap: () => _push(context, const SetupWizardScreen())),
                  const SizedBox(height: 14),
                ],
                if (showHero) ...[
                  // Design A (25/12/2026): one big ring + Day/Week/Month.
                  SemesterRingHero(
                    plan: data.semesterPlan!,
                    summary: data.semesterSummary!,
                    onOpen: () => _push(context, const SemesterDetailScreen()),
                    onEdit: () => _push(context, SemesterPlanFormScreen(existing: data.semesterPlan)),
                    budgetUsedPercent: overallBudgetPercent(data.budgetStatuses),
                    allowanceUsedPercent: data.allowanceSummary?.usagePercent,
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 24),
                ],
                if (data.survival != null && data.survivalSource != null && data.survival!.showBanner) ...[
                  GestureDetector(
                    onTap: () => _push(context, const SurvivalDetailScreen()),
                    child: SurvivalModeBanner(
                      assessment: data.survival!,
                      source: data.survivalSource!,
                      cutBack: data.cutBackSuggestion,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (!showHero) ...[
                  SemesterOverviewCard(
                    plan: data.semesterPlan,
                    summary: data.semesterSummary,
                    onCreate: () => _push(context, const SemesterPlanFormScreen()),
                    onEdit: () => _push(context, SemesterPlanFormScreen(existing: data.semesterPlan)),
                    onOpen: () => _push(context, const SemesterDetailScreen()),
                    projectedSavingsCents: data.savingsProjection?.projectedTotalCents,
                  ),
                  const SizedBox(height: 14),
                ],
                // 21/12/2026: Home keeps only the semester card, recent
                // transactions and Learn. Allowance, budget, month summary,
                // insights and savings are in Profile, Budget and Reports.
                RecentTransactionsCard(
                  transactions: data.recent,
                  onAdd: () => showQuickAddSheet(context),
                  onTapTransaction: (t) => _push(context, TransactionFormScreen(existing: t)),
                  onSeeAll: () => onGoToTab(1),
                ),
                const SizedBox(height: 14),
                LearnCard(
                  data: data,
                  onOpen: () => _push(context, const LearnScreen()),
                  onOpenTopic: (key) => _push(context, ArticleScreen(topicKey: key)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String greeting;
  final StudentProfile? profile;
  final int unreadCount;
  final VoidCallback onProfileTap;
  final VoidCallback onBellTap;
  const _Header({
    required this.greeting,
    required this.profile,
    required this.unreadCount,
    required this.onProfileTap,
    required this.onBellTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final university = p == null || !p.isAcademicInfoComplete ? null : _shortUniversity(p.university);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: const TextStyle(fontSize: 12, color: AppColors.gray500, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                '${p?.firstName ?? context.s.studentFallbackName} 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
              if (p != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (university != null) _Pill(icon: Icons.account_balance_outlined, text: university),
                    _Pill(icon: Icons.school_outlined, text: context.s.yearSemesterShort(p.yearOfStudy, p.currentSemester)),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        _Bell(count: unreadCount, onTap: onBellTap),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onProfileTap,
          child: ProfileAvatar(profile: p, size: 42),
        ),
      ],
    );
  }

  /// "Universiti Pendidikan Sultan Idris (UPSI)" -> "UPSI"
  static String _shortUniversity(String name) {
    final match = RegExp(r'\(([^)]+)\)\s*$').firstMatch(name);
    return match?.group(1) ?? name;
  }
}

class _SetupCard extends StatelessWidget {
  final VoidCallback onTap;
  const _SetupCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.limeBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.green200),
          ),
          child: Row(
            children: [
              const Icon(Icons.rocket_launch_outlined, size: 26, color: AppColors.green800),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.s.setupTitle,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(context.s.setupSubtitle,
                        style: const TextStyle(fontSize: 12, color: AppColors.green800)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.green800),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _AddOption({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
    );
  }
}

class _Bell extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _Bell({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.gray200)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.notifications_outlined, size: 21, color: AppColors.ink,
                  semanticLabel: count > 0 ? context.s.unreadNotifications(count) : context.s.notifications),
              if (count > 0)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      count > 9 ? '9+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: AppColors.green50, borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.green700),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green800)),
          ),
        ],
      ),
    );
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(color: AppColors.green100, borderRadius: BorderRadius.circular(22)),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.green700),
          const SizedBox(height: 12),
          Text(context.s.loadingBudget, style: const TextStyle(fontSize: 12.5, color: AppColors.green800)),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(message),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18, color: AppColors.green700),
            label: Text(context.s.tryAgain, style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
