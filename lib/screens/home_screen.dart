import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/savings_goal.dart';
import '../models/student_profile.dart';
import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/dashboard/allowance_tracker_card.dart';
import '../widgets/dashboard/month_summary_card.dart';
import '../widgets/dashboard/quick_actions.dart';
import '../widgets/dashboard/recent_transactions_card.dart';
import '../widgets/dashboard/savings_goals_card.dart';
import '../widgets/dashboard/semester_overview_card.dart';
import '../widgets/dashboard/spending_insights_card.dart';
import '../widgets/dashboard/survival_mode_banner.dart';
import '../widgets/form_fields.dart';
import 'allowance_form_screen.dart';
import 'notifications_screen.dart';
import 'savings_contribution_sheet.dart';
import 'insights_detail_screen.dart';
import 'savings_goal_form_screen.dart';
import 'semester_plan_form_screen.dart';
import 'shared_expense_screen.dart';
import 'survival_detail_screen.dart';
import 'transaction_form_screen.dart';

/// Student Financial Dashboard. Every number here comes from Supabase.
class HomeScreen extends StatelessWidget {
  final void Function(int) onGoToTab;
  const HomeScreen({super.key, required this.onGoToTab});

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final profile = profileProvider.profile;
    final data = dashboard.data;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.green700,
          onRefresh: () async {
            await Future.wait([dashboard.refresh(), profileProvider.refresh()]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _Header(
                greeting: _greeting(),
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
                  ErrorBanner('Could not refresh: ${dashboard.error}'),
                  const SizedBox(height: 12),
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
                AllowanceTrackerCard(
                  onDetails: data.survival == null ? null : () => _push(context, const SurvivalDetailScreen()),
                  allowance: data.allowance,
                  summary: data.allowanceSummary,
                  onSetUp: () => _push(context, const AllowanceFormScreen()),
                  onEdit: () => _push(context, AllowanceFormScreen(existing: data.allowance)),
                  onRecordNew: () => _push(context, const AllowanceFormScreen()),
                ),
                const SizedBox(height: 14),
                QuickActions(actions: [
                  QuickAction(Icons.remove_circle_outline, 'Expense',
                      () => _push(context, const TransactionFormScreen())),
                  QuickAction(Icons.add_circle_outline, 'Income',
                      () => _push(context, const TransactionFormScreen(initialIsExpense: false))),
                  QuickAction(Icons.account_balance_wallet_outlined, 'Allowance',
                      () => _push(context, AllowanceFormScreen(existing: data.allowance))),
                  QuickAction(Icons.calendar_month_outlined, 'Semester',
                      () => _push(context, SemesterPlanFormScreen(existing: data.semesterPlan))),
                  QuickAction(Icons.call_split, 'Split', () => _push(context, const SharedExpenseScreen())),
                ]),
                const SizedBox(height: 14),
                SemesterOverviewCard(
                  plan: data.semesterPlan,
                  summary: data.semesterSummary,
                  onCreate: () => _push(context, const SemesterPlanFormScreen()),
                  onEdit: () => _push(context, SemesterPlanFormScreen(existing: data.semesterPlan)),
                ),
                const SizedBox(height: 14),
                MonthSummaryCard(totals: data.thisMonth),
                const SizedBox(height: 14),
                SpendingInsightsCard(
                  groups: data.spendingGroups,
                  insight: data.insight,
                  expenseCount: data.thisMonth.expenseCount,
                  onAddExpense: () => _push(context, const TransactionFormScreen()),
                  onDetails: () => _push(context, const InsightsDetailScreen()),
                ),
                const SizedBox(height: 14),
                SavingsGoalsCard(
                  goals: data.goals,
                  onNewGoal: () => _push(context, const SavingsGoalFormScreen()),
                  onUseTemplate: (key) => _push(context, SavingsGoalFormScreen(initialTemplateKey: key)),
                  onAddMoney: (SavingsGoal goal) => showSavingsContributionSheet(context, goal),
                ),
                const SizedBox(height: 14),
                RecentTransactionsCard(
                  transactions: data.recent,
                  onAdd: () => _push(context, const TransactionFormScreen()),
                  onTapTransaction: (t) => _push(context, TransactionFormScreen(existing: t)),
                  onSeeAll: () => onGoToTab(1),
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
                '${p?.firstName ?? 'Student'} 👋',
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
                    _Pill(icon: Icons.school_outlined, text: 'Year ${p.yearOfStudy} · Sem ${p.currentSemester}'),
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
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              p?.initials ?? '?',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.darkGreen),
            ),
          ),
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

class _Bell extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _Bell({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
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
                  semanticLabel: count > 0 ? '$count unread notifications' : 'Notifications'),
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
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.green700),
          SizedBox(height: 12),
          Text('Loading your budget…', style: TextStyle(fontSize: 12.5, color: AppColors.green800)),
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
            label: const Text('Try again', style: TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
