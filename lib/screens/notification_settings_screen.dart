import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notification_settings.dart';
import '../providers/dashboard_provider.dart';
import '../services/local_notification_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/dashboard/dashboard_card.dart';
import '../widgets/form_fields.dart';

/// Phone notification preferences (Android).
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool? _systemAllowed;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final allowed = await LocalNotificationService.instance.areEnabled();
    if (mounted) setState(() => _systemAllowed = allowed);
  }

  Future<void> _save(NotificationSettings settings) async {
    setState(() => _isSaving = true);
    try {
      await context.read<DashboardProvider>().saveNotificationSettings(settings);
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleEnabled(NotificationSettings current, bool value) async {
    if (value) {
      final allowed = await LocalNotificationService.instance.requestPermission();
      if (!mounted) return;
      setState(() => _systemAllowed = allowed);
      if (!allowed) {
        showAppSnackBar(
          context,
          'Notifications are blocked. Allow them in Android Settings → Apps → MyBudget → Notifications.',
          isError: true,
        );
      }
    }
    await _save(current.copyWith(enabled: value));
  }

  Future<void> _pickTime(NotificationSettings current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null || !mounted) return;
    await _save(current.copyWith(dailyReminderMinutes: picked.hour * 60 + picked.minute));
  }

  Future<void> _test() async {
    final allowed = await LocalNotificationService.instance.areEnabled();
    if (!mounted) return;
    if (!allowed) {
      showAppSnackBar(context, 'Allow notifications first (switch above).', isError: true);
      return;
    }
    await LocalNotificationService.instance.showTest();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<DashboardProvider>().notificationSettings;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader('Notification settings'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  if (_systemAllowed == false && settings.enabled) ...[
                    const InfoBox(
                      'Android is blocking MyBudget notifications. Turn them on in Android Settings → Apps → '
                      'MyBudget → Notifications. In-app alerts (the bell on Home) still work.',
                    ),
                    const SizedBox(height: 14),
                  ],
                  DashboardCard(
                    title: 'Phone notifications',
                    icon: Icons.notifications_active_outlined,
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: settings.enabled,
                          onChanged: _isSaving ? null : (v) => _toggleEnabled(settings, v),
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show notifications on my phone',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          subtitle: const Text('Budget alerts, low allowance and upcoming payments',
                              style: TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                        ),
                        SwitchListTile(
                          value: settings.dailyReminderEnabled,
                          onChanged: _isSaving || !settings.enabled
                              ? null
                              : (v) => _save(settings.copyWith(dailyReminderEnabled: v)),
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Daily spending reminder',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          subtitle: const Text('A gentle nudge to record what you spent today',
                              style: TextStyle(fontSize: 11.5, color: AppColors.gray600)),
                        ),
                        ListTile(
                          enabled: settings.enabled && settings.dailyReminderEnabled && !_isSaving,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.schedule, color: AppColors.green700),
                          title: const Text('Reminder time',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          trailing: Text(settings.timeLabel,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.green700)),
                          onTap: () => _pickTime(settings),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SecondaryButton(label: 'Send a test notification', onPressed: settings.enabled ? _test : null),
                  const SizedBox(height: 14),
                  const Text(
                    'Reminders are scheduled on this phone (Malaysia time). Android may deliver them a few minutes '
                    'late to save battery. Notifications are available on Android only.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.gray500, height: 1.4),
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
