import '../../../core/formatters.dart';
import '../domain/notifications_entities.dart';

/// JSON API → entity notifikasi. Satu-satunya tempat nama kolom API dikenal.

AppNotification appNotificationFromJson(Map<String, dynamic> j) => AppNotification(
  id: j['id'].toString(),
  type: j['type'] ?? '',
  title: j['title'] ?? '',
  body: j['body'] ?? '',
  createdAt: parseDate(j['created_at']) ?? DateTime.now(),
  isRead: j['is_read'] == true,
  period: switch (j['data']) {
    {'period': final Object p} => p.toString(),
    _ => null,
  },
);
