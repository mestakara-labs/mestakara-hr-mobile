import '../../../core/domain/result.dart';
import 'notifications_entities.dart';

/// Kontrak data notifikasi dari server. Implementasi:
/// data/notifications_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class NotificationsRepository {
  /// GET /mobile/notifications
  Future<Result<List<AppNotification>>> list();

  // TODO(backend): endpoint "tandai semua dibaca" belum ada di PRD.
  // Untuk sementara status dibaca hanya diubah di layar.
}
