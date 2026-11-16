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
}
