import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/notifications_entities.dart';
import '../domain/notifications_repository.dart';
import 'notifications_remote_data_source.dart';

/// Rangkaian dependensi fitur notifikasi (DI lewat Riverpod).
/// Di tes, ganti dengan `notificationsRepositoryProvider.overrideWithValue(...)`.
final notificationsRemoteDataSourceProvider = Provider(
  (ref) => NotificationsRemoteDataSource(ref.watch(dioProvider)),
);

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepositoryImpl(ref.watch(notificationsRemoteDataSourceProvider)),
);

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._remote);

  final NotificationsRemoteDataSource _remote;

  @override
  Future<Result<List<AppNotification>>> list() => guard(_remote.list);

  @override
  Future<Result<void>> markAllRead() => guard(_remote.markAllRead);
}
