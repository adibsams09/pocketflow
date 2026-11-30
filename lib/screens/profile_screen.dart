import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/student_options.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/form_fields.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';
import 'notifications_screen.dart';
import 'recurring_list_screen.dart';
import 'shared_expense_screen.dart';

class ProfileScreen extends StatelessWidget {
  /// Switches the bottom tab (2 = Budget). Optional so the screen can be
  /// shown on its own.
  final void Function(int)? onGoToTab;
  const ProfileScreen({super.key, this.onGoToTab});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to log in again to see your budget.',
      confirmLabel: 'Log out',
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

  void _comingSoon(BuildContext context) {
    showAppSnackBar(context, 'This feature is coming soon.');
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
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Text('Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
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
                          message: provider.error ?? 'Could not load your profile.',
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
                          color: AppColors.white,
                          border: Border.all(color: AppColors.gray200),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _MenuTile(
                              icon: Icons.school_outlined,
                              title: 'Edit student profile',
                              sub: 'Name, university, programme, semester',
                              onTap: profile == null ? null : () => _openEdit(context, profile),
                            ),
                            _MenuTile(
                              icon: Icons.track_changes_outlined,
                              title: 'Monthly budget',
                              sub: 'Set your monthly spending limits',
                              onTap: onGoToTab == null ? null : () => onGoToTab!(2),
                            ),
                            _MenuTile(
                              icon: Icons.repeat,
                              title: 'Recurring transactions',
                              sub: 'Rent, phone plan, weekly allowance',
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const RecurringListScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.call_split,
                              title: 'Shared expenses',
                              sub: 'Split rent, bills and group meals',
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const SharedExpenseScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.notifications_outlined,
                              title: 'Notifications',
                              sub: 'Your budget alerts',
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.settings_outlined,
                              title: 'Notification settings',
                              sub: 'Phone notifications, daily reminder time',
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                            ),
                            _MenuTile(
                              icon: Icons.shield_outlined,
                              title: 'Privacy & security',
                              sub: 'Your data is visible only to you',
                              showBorder: false,
                              onTap: () => _comingSoon(context),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          border: Border.all(color: AppColors.gray200),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _MenuTile(
                          icon: Icons.logout_outlined,
                          title: 'Log out',
                          sub: '',
                          danger: true,
                          showBorder: false,
                          showChevron: false,
                          onTap: () => _logout(context),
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
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  profile.initials,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.darkGreen),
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
                      style: const TextStyle(fontSize: 11, color: AppColors.green200),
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
              _Chip('Year ${profile.yearOfStudy}'),
              _Chip('Semester ${profile.currentSemester}'),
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
        Icon(icon, size: 14, color: AppColors.green100),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.green100, fontWeight: FontWeight.w600, height: 1.3),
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
            label: const Text('Try again', style: TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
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
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppColors.amber),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Complete your academic profile so MyBudget can plan around your semester.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF7A5518), fontWeight: FontWeight.w600, height: 1.35),
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: AppColors.amber),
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
