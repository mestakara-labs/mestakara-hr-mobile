import '../../../core/domain/result.dart';
import 'organization_entities.dart';

/// Kontrak data kelompok kerja & riwayat jabatan (PRD 4.16, hanya baca).
/// Implementasi: data/organization_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class OrganizationRepository {
  /// GET /mobile/work-group
  /// null = karyawan bukan anggota regu mana pun.
  Future<Result<WorkGroup?>> workGroup();

  /// GET /mobile/assignment-history
  Future<Result<AssignmentHistory>> assignmentHistory();

  /// GET /mobile/organization — atasan berjenjang & bawahan langsung.
  Future<Result<OrgChart>> organization();
}
