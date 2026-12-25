import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/app_notification.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';
import 'notification_settings_screen.dart';

/// In-app alerts: budget 80% / 100% / exceeded, low allowance,
/// savings and semester deadlines.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final items = provider.data?.notifications ?? const <AppNotification>[];
    final unread = provider.data?.unreadCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: ScreenHeader(context.s.notifications)),
                IconButton(
                  tooltip: context.s.notificationSettings,
                  icon: const Icon(Icons.settings_outlined, color: AppColors.gray700),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                ),
                if (unread > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 12, top: 8),
                    child: TextButton(
                      onPressed: () async {
                        try {
                          await provider.markAllNotificationsRead();
                        } catch (e) {
                          if (context.mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
                        }
                      },
                      child: Text(context.s.markAllRead,
                          style: const TextStyle(color: AppColors.green700, fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.green700,
                onRefresh: provider.refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                  children: [
                    if (items.isEmpty)
                      DashboardCard(
                        title: context.s.allCaughtUp,
                        icon: Icons.notifications_none,
                        child: EmptyStateContent(
                          icon: Icons.notifications_active_outlined,
                          title: context.s.noNotificationsYet,
                          message: context.s.notificationsAppearHere,
                        ),
                      )
                    else
                      for (final n in items)
                        _NotificationTile(
                          notification: n,
                          onTap: n.isRead
                              ? null
                              : () async {
                                  try {
                                    await provider.markNotificationRead(n.id);
                                  } catch (e) {
                                    if (context.mounted) {
                                      showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
                                    }
                                  }
                                },
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback? onTap;
  const _NotificationTile({required this.notification, required this.onTap});

  (IconData, Color) _style(String type) {
    switch (type) {
      case 'budget_80':
        return (Icons.speed_outlined, AppColors.amber);
      case 'budget_100':
      case 'budget_exceeded':
        return (Icons.warning_amber_rounded, AppColors.red);
      case 'low_allowance':
        return (Icons.account_balance_wallet_outlined, AppColors.red);
      case 'savings_deadline':
        return (Icons.savings_outlined, AppColors.green700);
      case 'semester_deadline':
        return (Icons.calendar_month_outlined, AppColors.green700);
      default:
        return (Icons.info_outline, AppColors.gray600);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final (icon, color) = _style(n.type);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: n.isRead ? AppColors.surface : AppColors.limeBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: n.isRead ? AppColors.gray200 : AppColors.green200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                            color: AppColors.ink,
                          )),
                      const SizedBox(height: 3),
                      Text(n.message, style: const TextStyle(fontSize: 12.5, color: AppColors.gray700, height: 1.4)),
                      const SizedBox(height: 6),
                      Text(AppDates.formatRelative(n.createdAt),
                          style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
                    ],
                  ),
                ),
                if (!n.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 4, left: 6),
                    decoration: const BoxDecoration(color: AppColors.green600, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
