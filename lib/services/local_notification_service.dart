import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_strings.dart';
import '../models/app_notification.dart';
import '../utils/reminder_planner.dart';

/// Shows Android system notifications (outside the app) and schedules
/// reminders on the phone. No server is involved.
///
/// All of Malaysia uses one time zone, so reminders are scheduled in
/// Asia/Kuala_Lumpur. iOS is not set up (the app is built on Windows).
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _alertChannel = AndroidNotificationDetails(
    'mybudget_alerts',
    'Budget alerts',
    channelDescription: 'Budget limits, low allowance and deadline alerts',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _reminderChannel = AndroidNotificationDetails(
    'mybudget_reminders',
    'Reminders',
    channelDescription: 'Daily spending reminder and upcoming payments',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (_initialized || !_supported) return;
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _initialized = true;
    } catch (e) {
      // Notifications are optional: the app keeps working without them.
      debugPrint('Notification init failed: $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Whether Android currently allows this app to show notifications.
  Future<bool> areEnabled() async {
    if (!_initialized) return false;
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Shows the Android permission prompt (Android 13+). Returns true if allowed.
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  /// Shows newly created in-app alerts as system notifications.
  Future<void> showAlerts(List<AppNotification> alerts) async {
    if (!_initialized || alerts.isEmpty) return;
    for (final a in alerts) {
      try {
        await _plugin.show(
          id: stableId('alert:${a.dedupeKey}', base: 2000000),
          title: a.title,
          body: a.message,
          notificationDetails: const NotificationDetails(android: _alertChannel),
        );
      } catch (e) {
        debugPrint('Could not show notification: $e');
      }
    }
  }

  Future<void> showTest() async {
    if (!_initialized) return;
    await _plugin.show(
      id: 999,
      title: S.current.testNotificationTitle,
      body: S.current.testNotificationBody,
      notificationDetails: const NotificationDetails(android: _alertChannel),
    );
  }

  /// Replaces all scheduled reminders with [reminders].
  Future<void> syncReminders(List<PlannedReminder> reminders) async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.when, tz.local),
          notificationDetails: const NotificationDetails(android: _reminderChannel),
          // Inexact: Android may deliver a few minutes late, but no special
          // "exact alarm" permission is needed.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: r.repeatsDaily ? DateTimeComponents.time : null,
        );
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}
