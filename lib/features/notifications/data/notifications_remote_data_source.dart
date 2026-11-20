import 'package:dio/dio.dart';

import '../domain/notifications_entities.dart';
import 'notifications_mapper.dart';

/// Panggilan API notifikasi (NOTIF-01, NOTIF-02).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [NotificationsRepositoryImpl].
class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/notifications
  Future<List<AppNotification>> list() async {
    final res = await _dio.get('/mobile/notifications');
    return (res.data['data'] as List).map((e) => appNotificationFromJson(e)).toList();
  }

  /// POST /mobile/notifications/read — body `{ids?}`; tanpa ids = semua.
  Future<void> markAllRead() async {
    await _dio.post('/mobile/notifications/read', data: <String, dynamic>{});
  }
}
