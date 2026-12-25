import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/notification_settings.dart';
import '../providers/dashboard_provider.dart';
import '../services/local_notification_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import '../widgets/design_a.dart';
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
          context.s.notificationsBlocked,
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
      showAppSnackBar(context, context.s.allowNotificationsFirst, isError: true);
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
            ScreenHeader(context.s.notificationSettings),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                children: [
                  if (_systemAllowed == false && settings.enabled) ...[
                    NoteBox(context.s.androidBlocking, kind: NoteKind.warning),
                    const SizedBox(height: 18),
                  ],
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SwitchRow(
                          title: context.s.showNotificationsOnPhone,
                          subtitle: context.s.showNotificationsSub,
                          value: settings.enabled,
                          onChanged: _isSaving ? null : (v) => _toggleEnabled(settings, v),
                        ),
                        const SizedBox(height: 8),
                        SwitchRow(
                          title: context.s.dailyReminder,
                          subtitle: context.s.dailyReminderSub,
                          value: settings.dailyReminderEnabled,
                          onChanged: _isSaving || !settings.enabled
                              ? null
                              : (v) => _save(settings.copyWith(dailyReminderEnabled: v)),
                        ),
                        const SizedBox(height: 12),
                        FieldLabel(context.s.reminderTime),
                        PickBox(
                          text: settings.timeLabel,
                          icon: Icons.schedule,
                          onTap: settings.enabled && settings.dailyReminderEnabled && !_isSaving
                              ? () => _pickTime(settings)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SecondaryButton(label: context.s.sendTestNotification, onPressed: settings.enabled ? _test : null),
                  const SizedBox(height: 14),
                  Text(context.s.remindersScheduledInfo, style: mutedText),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
