import '../../../core/domain/result.dart';
import 'leave_entities.dart';

/// Kontrak data izin & cuti. Implementasi: data/leave_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class LeaveRepository {
  /// GET /mobile/leave-summary
  Future<Result<LeaveSummary>> summary();

  /// GET /mobile/leave-types — jenis izin & cuti yang aktif.
  Future<Result<List<LeaveType>>> types();

  /// GET /mobile/leave-requests — riwayat pengajuan milik sendiri.
  Future<Result<List<LeaveRequest>>> requests();

  /// GET /mobile/leave-substitutes — rekan yang bisa menjadi pengganti.
  Future<Result<List<Substitute>>> substitutes();

  /// POST /mobile/leave-requests
  Future<Result<void>> submit(LeaveSubmission submission);

  /// POST /mobile/leave-requests/{id}/cancel — hanya yang masih menunggu (LEAVE-06).
  Future<Result<void>> cancel(String id);
}
