import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/app_notification.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/error_messages.dart';
import '../widgets/design_a.dart';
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
            ScreenHeader(
              context.s.notifications,
              trailing: CircleButton(
                icon: Icons.settings_outlined,
                tooltip: context.s.notificationSettings,
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
              ),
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
                      EmptyPage(
                        icon: Icons.notifications_outlined,
                        title: context.s.noNotificationsYet,
                        message: context.s.notificationsAppearHere,
                      ),
                    if (unread > 0) ...[
                      Row(
                        children: [
                          Expanded(child: Text(context.s.unreadCount(unread), style: mutedText)),
                          QuietButton(
                            label: context.s.markAllRead,
                            onPressed: () async {
                              try {
                                await provider.markAllNotificationsRead();
                              } catch (e) {
                                if (context.mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final n in items.where((n) => !n.isRead))
                        _NotificationTile(
                          notification: n,
                          onTap: () async {
                            try {
                              await provider.markNotificationRead(n.id);
                            } catch (e) {
                              if (context.mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
                            }
                          },
                        ),
                      const SizedBox(height: 12),
                    ],
                    if (items.any((n) => n.isRead)) ...[
                      SectionTitle(context.s.alreadyRead),
                      const SizedBox(height: 8),
                      for (final n in items.where((n) => n.isRead)) _NotificationTile(notification: n, onTap: null),
                    ],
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
        return (Icons.speed_outlined, AppColors.orange);
      case 'budget_100':
      case 'budget_exceeded':
        return (Icons.warning_amber_rounded, AppColors.red);
      case 'low_allowance':
        return (Icons.account_balance_wallet_outlined, AppColors.red);
      case 'savings_deadline':
        return (Icons.savings_outlined, AppColors.gold);
      case 'semester_deadline':
        return (Icons.calendar_month_outlined, AppColors.gold);
      default:
        return (Icons.info_outline, AppColors.gray600);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final (icon, color) = _style(n.type);
    // Unread ones are cards; read ones sit quietly on the background.
    return Padding(
      padding: EdgeInsets.only(bottom: n.isRead ? 4 : 12),
      child: Material(
        color: n.isRead ? Colors.transparent : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: n.isRead ? const EdgeInsets.symmetric(vertical: 10) : const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RoundIcon(icon, color: n.isRead ? AppColors.gray600 : color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.title,
                          style: TextStyle(
                            fontSize: AppText.body,
                            fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.3,
                          )),
                      const SizedBox(height: 3),
                      Text(keepAmounts(n.message), style: mutedText),
                      const SizedBox(height: 6),
                      Text(AppDates.formatRelative(n.createdAt),
                          style: const TextStyle(fontSize: AppText.tiny, color: AppColors.gray600)),
                    ],
                  ),
                ),
                if (!n.isRead)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 6, left: 8),
                    decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
