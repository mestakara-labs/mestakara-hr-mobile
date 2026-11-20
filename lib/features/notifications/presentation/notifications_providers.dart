import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/notifications_repository_impl.dart';
import '../domain/notifications_entities.dart';

/// Daftar notifikasi dari server. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).
final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) async => (await ref.watch(notificationsRepositoryProvider).list()).valueOrThrow,
);

/// Aksi notifikasi.
final notificationActionsProvider = Provider(NotificationActions.new);

class NotificationActions {
  NotificationActions(this._ref);

  final Ref _ref;

  /// Tandai semua dibaca di server. Bila berhasil, daftar dimuat ulang.
  Future<Result<void>> markAllRead() async {
    final result = await _ref.read(notificationsRepositoryProvider).markAllRead();
    if (result is Ok) _ref.invalidate(notificationsProvider);
    return result;
  }
}
