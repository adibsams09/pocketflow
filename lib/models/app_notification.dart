/// An in-app alert (rows in `notifications`).
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final String dedupeKey;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.dedupeKey,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      type: map['type'] as String,
      title: (map['title'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      dedupeKey: (map['dedupe_key'] as String?) ?? '',
      isRead: (map['is_read'] as bool?) ?? false,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}

/// A notification to be created (before it has an id).
class NotificationDraft {
  final String type;
  final String title;
  final String message;
  final String dedupeKey;

  const NotificationDraft({
    required this.type,
    required this.title,
    required this.message,
    required this.dedupeKey,
  });

  Map<String, dynamic> toMap() => {
        'type': type,
        'title': title,
        'message': message,
        'dedupe_key': dedupeKey,
      };
}
