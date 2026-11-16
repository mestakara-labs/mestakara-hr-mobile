import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';

/// Satu notifikasi dari server.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
  });

  final String id;

  /// Jenis, mis. reminder_clock_in, reminder_clock_out, period_lock,
  /// sync_success, correction.
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  AppNotification markRead() => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
  );

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'].toString(),
    type: j['type'] ?? '',
    title: j['title'] ?? '',
    body: j['body'] ?? '',
    createdAt: parseDate(j['created_at']) ?? DateTime.now(),
    isRead: j['is_read'] == true,
  );
}

class NotificationsApi {
  /// GET /mobile/notifications
  static Future<List<AppNotification>> list() async {
    final res = await Api.dio.get('/mobile/notifications');
    return (res.data['data'] as List).map((e) => AppNotification.fromJson(e)).toList();
  }

  // TODO(backend): endpoint "tandai semua dibaca" belum ada di PRD.
  // Untuk sementara status dibaca hanya diubah di layar.
}

final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) => NotificationsApi.list(),
);
