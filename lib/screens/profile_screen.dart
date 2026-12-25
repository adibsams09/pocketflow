import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../l10n/app_language.dart';
import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/form_fields.dart';
import '../widgets/language_picker.dart';
import '../widgets/profile_avatar.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';
import 'notifications_screen.dart';
import 'allowance_detail_screen.dart';
import 'categories_screen.dart';
import 'learn_screen.dart';
import 'privacy_security_screen.dart';
import 'recurring_list_screen.dart';
import 'reset_data_dialog.dart';
import 'savings_goals_screen.dart';
import 'shared_expense_screen.dart';

class ProfileScreen extends StatelessWidget {
  /// Switches the bottom tab (2 = Budget). Optional so the screen can be
  /// shown on its own.
  final void Function(int)? onGoToTab;
  const ProfileScreen({super.key, this.onGoToTab});

  Future<void> _reset(BuildContext context) async {
    final done = await showResetDataDialog(context);
    if (!done || !context.mounted) return;
    showAppSnackBar(context, context.s.allDataDeleted);
    onGoToTab?.call(0);
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.s.logOutQ,
      message: context.s.logOutMessage,
      confirmLabel: context.s.logOut,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      // AuthGate listens for the sign-out and shows the Welcome screen.
      await AuthService().signOut();
    } catch (e) {
      if (!context.mounted) return;
      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final profile = provider.profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Text(context.s.navProfile, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.green700,
                onRefresh: provider.refresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (profile != null)
                        _ProfileHeader(profile: profile)
                      else if (provider.isLoading)
                        const _HeaderPlaceholder()
                      else
                        _ProfileError(
                          message: provider.error ?? context.s.couldNotLoadProfile,
                          onRetry: provider.refresh,
                        ),
                      if (profile != null && !profile.isAcademicInfoComplete) ...[
                        const SizedBox(height: 12),
                        _CompleteProfileBanner(
                          onTap: () => _openEdit(context, profile),
                        ),
                      ],
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.gray200),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _MenuTile(
                              icon: Icons.translate,
                              title: context.s.language,
                              sub: context.watch<LanguageProvider>().language.nativeName,
                              onTap: () => showLanguagePicker(context),
                            ),
                            _MenuTile(
                              icon: Icons.school_outlined,
                              title: context.s.editStudentProfile,
                              sub: context.s.editProfileSub,
                              onTap: profile == null ? null : () => _openEdit(context, profile),
                            ),
                            _MenuTile(
                              icon: Icons.track_changes_outlined,
                              title: context.s.monthlyBudget,
                              sub: context.s.monthlyBudgetSub,
                              onTap: onGoToTab == null ? null : () => onGoToTab!(2),
                            ),
                            _MenuTile(
                              icon: Icons.account_balance_wallet_outlined,
                              title: context.s.allowance,
                              sub: context.s.allowanceSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const AllowanceDetailScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.savings_outlined,
                              title: context.s.savingsGoals,
                              sub: context.s.savingsGoalsSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const SavingsGoalsScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.repeat,
                              title: context.s.recurringTransactions,
                              sub: context.s.recurringSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const RecurringListScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.school_outlined,
                              title: context.s.learn,
                              sub: context.s.learnSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const LearnScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.category_outlined,
                              title: context.s.myCategories,
                              sub: context.s.myCategoriesSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.call_split,
                              title: context.s.sharedExpenses,
                              sub: context.s.sharedExpensesSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const SharedExpenseScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.notifications_outlined,
                              title: context.s.notifications,
                              sub: context.s.notificationsSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.settings_outlined,
                              title: context.s.notificationSettings,
                              sub: context.s.notificationSettingsSub,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.shield_outlined,
                              title: context.s.privacySecurity,
                              sub: context.s.privacySecuritySub,
                              showBorder: false,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const PrivacySecurityScreen())),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.gray200),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _MenuTile(
                              icon: Icons.delete_forever_outlined,
                              title: context.s.resetAllMyData,
                              sub: context.s.resetAllMyDataSub,
                              danger: true,
                              showChevron: false,
                              onTap: () => _reset(context),
                            ),
                            _MenuTile(
                              icon: Icons.logout_outlined,
                              title: context.s.logOut,
                              sub: '',
                              danger: true,
                              showBorder: false,
                              showChevron: false,
                              onTap: () => _logout(context),
                            ),
                          ],
                        ),
                      ),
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

  void _openEdit(BuildContext context, StudentProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile)),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final StudentProfile profile;
  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    final source = financialSourceFor(profile.mainFinancialSource);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Tap the avatar to choose a cat (24/12/2026).
              Semantics(
                button: true,
                label: context.s.changeAvatar,
                child: InkWell(
                  onTap: () => showAvatarPicker(context),
                  customBorder: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ProfileAvatar(profile: profile, size: 56),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.surface, width: 2),
                          ),
                          child: const Icon(Icons.edit_rounded, size: 12, color: AppColors.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.heroMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _HeaderLine(icon: Icons.account_balance_outlined, text: profile.university),
          const SizedBox(height: 6),
          _HeaderLine(icon: Icons.menu_book_outlined, text: profile.programme),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(context.s.yearN(profile.yearOfStudy)),
              _Chip(context.s.semesterN(profile.currentSemester)),
              _Chip(source.label, icon: source.icon),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HeaderLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.heroMuted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.heroMuted, fontWeight: FontWeight.w600, height: 1.3),
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData? icon;
  const _Chip(this.label, {this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.white14, borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: AppColors.lime),
            const SizedBox(width: 5),
          ],
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.white)),
        ],
      ),
    );
  }
}

class _HeaderPlaceholder extends StatelessWidget {
  const _HeaderPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(color: AppColors.green100, borderRadius: BorderRadius.circular(18)),
      alignment: Alignment.center,
      child: const CircularProgressIndicator(color: AppColors.green700),
    );
  }
}

class _ProfileError extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ProfileError({required this.message, required this.onRetry});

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

class _CompleteProfileBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _CompleteProfileBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.amberBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 18, color: AppColors.amber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.s.completeAcademicProfile,
                  style: const TextStyle(fontSize: 12, color: AppColors.goldLight, fontWeight: FontWeight.w600, height: 1.35),
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.amber),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final bool danger;
  final bool showBorder;
  final bool showChevron;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.sub,
    this.danger = false,
    this.showBorder = true,
    this.showChevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          border: showBorder ? const Border(bottom: BorderSide(color: AppColors.gray100)) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: danger ? AppColors.redBg : AppColors.green100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: danger ? AppColors.red : AppColors.green700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: danger ? AppColors.red : AppColors.ink),
                  ),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.gray600)),
                  ],
                ],
              ),
            ),
            if (showChevron) const Icon(Icons.chevron_right, size: 18, color: AppColors.gray500),
          ],
        ),
      ),
    );
  }
}
