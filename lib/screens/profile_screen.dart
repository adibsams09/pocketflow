import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_language.dart';
import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import '../widgets/design_a.dart';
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
import 'semester_detail_screen.dart';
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
      icon: Icons.logout,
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: ScreenTitle(context.s.navProfile),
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
                        _ProfileHeader(profile: profile, onEdit: () => _openEdit(context, profile))
                      else if (provider.isLoading)
                        const _HeaderPlaceholder()
                      else
                        _ProfileError(
                          message: provider.error ?? context.s.couldNotLoadProfile,
                          onRetry: provider.refresh,
                        ),
                      if (profile != null && !profile.isAcademicInfoComplete) ...[
                        const SizedBox(height: 12),
                        NoteBox(context.s.completeAcademicProfile,
                            kind: NoteKind.warning, onTap: () => _openEdit(context, profile)),
                      ],
                      const SizedBox(height: 22),
                      SectionTitle(context.s.sectionMoney),
                      const SizedBox(height: 6),
                      NavRow(
                        icon: Icons.account_balance_wallet_outlined,
                        title: context.s.allowance,
                        subtitle: context.s.allowanceSub,
                        onTap: () => _open(context, const AllowanceDetailScreen()),
                      ),
                      NavRow(
                        icon: Icons.calendar_month_outlined,
                        title: context.s.semesterWord,
                        subtitle: context.s.semesterSub,
                        onTap: () => _open(context, const SemesterDetailScreen()),
                      ),
                      NavRow(
                        icon: Icons.track_changes_outlined,
                        title: context.s.monthlyBudget,
                        subtitle: context.s.monthlyBudgetSub,
                        onTap: onGoToTab == null ? null : () => onGoToTab!(2),
                      ),
                      NavRow(
                        icon: Icons.savings_outlined,
                        title: context.s.savingsGoals,
                        subtitle: context.s.savingsGoalsSub,
                        onTap: () => _open(context, const SavingsGoalsScreen()),
                      ),
                      NavRow(
                        icon: Icons.repeat,
                        title: context.s.recurringTransactions,
                        subtitle: context.s.recurringSub,
                        onTap: () => _open(context, const RecurringListScreen()),
                      ),
                      NavRow(
                        icon: Icons.call_split,
                        title: context.s.sharedExpenses,
                        subtitle: context.s.sharedExpensesSub,
                        onTap: () => _open(context, const SharedExpenseScreen()),
                      ),
                      NavRow(
                        icon: Icons.sell_outlined,
                        title: context.s.myCategories,
                        subtitle: context.s.myCategoriesSub,
                        onTap: () => _open(context, const CategoriesScreen()),
                      ),
                      const SizedBox(height: 22),
                      SectionTitle(context.s.learn),
                      const SizedBox(height: 6),
                      NavRow(
                        icon: Icons.menu_book_outlined,
                        title: context.s.financialLiteracy,
                        subtitle: context.s.learnSub,
                        onTap: () => _open(context, const LearnScreen()),
                      ),
                      const SizedBox(height: 22),
                      SectionTitle(context.s.sectionSettings),
                      const SizedBox(height: 6),
                      NavRow(
                        icon: Icons.language,
                        title: context.s.language,
                        subtitle: context.watch<LanguageProvider>().language.nativeName,
                        onTap: () => showLanguagePicker(context),
                      ),
                      NavRow(
                        icon: Icons.notifications_outlined,
                        title: context.s.notifications,
                        subtitle: context.s.notificationsSub,
                        onTap: () => _open(context, const NotificationsScreen()),
                      ),
                      NavRow(
                        icon: Icons.settings_outlined,
                        title: context.s.notificationSettings,
                        subtitle: context.s.notificationSettingsSub,
                        onTap: () => _open(context, const NotificationSettingsScreen()),
                      ),
                      NavRow(
                        icon: Icons.lock_outline,
                        title: context.s.privacySecurity,
                        subtitle: context.s.privacySecuritySub,
                        onTap: () => _open(context, const PrivacySecurityScreen()),
                      ),
                      NavRow(
                        icon: Icons.delete_forever_outlined,
                        title: context.s.resetAllMyData,
                        subtitle: context.s.resetAllMyDataSub,
                        danger: true,
                        onTap: () => _reset(context),
                      ),
                      const SizedBox(height: 18),
                      DangerButton(
                        label: context.s.logOut,
                        icon: Icons.logout,
                        outlined: true,
                        onPressed: () => _logout(context),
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

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  void _openEdit(BuildContext context, StudentProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile)),
    );
  }
}

/// Avatar, name, study year and email, with the edit button.
class _ProfileHeader extends StatelessWidget {
  final StudentProfile profile;
  final VoidCallback onEdit;
  const _ProfileHeader({required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Tap the avatar to choose a photo, a cat or the initials.
              Semantics(
                button: true,
                label: context.s.changeAvatar,
                child: InkWell(
                  onTap: () => showAvatarPicker(context),
                  customBorder: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ProfileAvatar(profile: profile, photo: context.watch<ProfileProvider>().photo, size: 72),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.surface, width: 3),
                          ),
                          child: const Icon(Icons.edit_rounded, size: 12, color: AppColors.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: AppText.section, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.25),
                    ),
                    const SizedBox(height: 4),
                    Text('${context.s.yearN(profile.yearOfStudy)} · ${context.s.semesterN(profile.currentSemester)}',
                        style: mutedText),
                    Text(profile.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: mutedText),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _HeaderLine(icon: Icons.account_balance_outlined, text: profile.university),
          const SizedBox(height: 6),
          _HeaderLine(icon: Icons.menu_book_outlined, text: profile.programme),
          const SizedBox(height: 16),
          SecondaryButton(label: context.s.editStudentProfile, icon: Icons.edit_outlined, onPressed: onEdit),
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
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: AppColors.gray600)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: mutedText)),
      ],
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
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
      alignment: Alignment.center,
      child: const CircularProgressIndicator(color: AppColors.gold),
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
          child: QuietButton(label: context.s.tryAgain, icon: Icons.refresh, onPressed: onRetry),
        ),
      ],
    );
  }
}
