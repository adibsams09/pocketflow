/// The student's notification preferences (columns in `profiles`).
class NotificationSettings {
  final bool enabled;
  final bool dailyReminderEnabled;

  /// Minutes after midnight, e.g. 21:00 -> 1260.
  final int dailyReminderMinutes;

  const NotificationSettings({
    this.enabled = true,
    this.dailyReminderEnabled = true,
    this.dailyReminderMinutes = 21 * 60,
  });

  int get hour => dailyReminderMinutes ~/ 60;
  int get minute => dailyReminderMinutes % 60;

  /// Reads "21:00:00" or "21:00" from the database.
  static int parseTime(String? value) {
    if (value == null || value.isEmpty) return 21 * 60;
    final parts = value.split(':');
    final h = int.tryParse(parts[0]) ?? 21;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return h.clamp(0, 23).toInt() * 60 + m.clamp(0, 59).toInt();
  }

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    return NotificationSettings(
      enabled: (map['notifications_enabled'] as bool?) ?? true,
      dailyReminderEnabled: (map['daily_reminder_enabled'] as bool?) ?? true,
      dailyReminderMinutes: parseTime(map['daily_reminder_time'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    final hh = hour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return {
      'notifications_enabled': enabled,
      'daily_reminder_enabled': dailyReminderEnabled,
      'daily_reminder_time': '$hh:$mm',
    };
  }

  NotificationSettings copyWith({bool? enabled, bool? dailyReminderEnabled, int? dailyReminderMinutes}) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderMinutes: dailyReminderMinutes ?? this.dailyReminderMinutes,
    );
  }

  /// "9:00 PM"
  String get timeLabel {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final suffix = hour < 12 ? 'AM' : 'PM';
    return '$h12:${minute.toString().padLeft(2, '0')} $suffix';
  }
}
