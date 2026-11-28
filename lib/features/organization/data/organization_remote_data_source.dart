import 'package:dio/dio.dart';

import '../../../core/local_db.dart';
import '../domain/organization_entities.dart';
import 'organization_mapper.dart';

/// Panggilan API kelompok kerja & riwayat jabatan (PRD 4.16, hanya baca).
/// Keduanya disimpan di cache agar tetap bisa dilihat saat offline.
///
/// Boleh melempar exception (DioException tanpa cache, error parsing);
/// semuanya diterjemahkan menjadi Failure oleh [OrganizationRepositoryImpl].
class OrganizationRemoteDataSource {
  const OrganizationRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/work-group
  /// null = karyawan bukan anggota regu mana pun.
  Future<WorkGroup?> workGroup() async {
    final json = await cachedFetch('work_group', () async {
      final res = await _dio.get('/mobile/work-group');
      return res.data['data'];
    });
    return json == null ? null : workGroupFromJson(json);
  }

  /// GET /mobile/assignment-history
  Future<AssignmentHistory> assignmentHistory() async {
    final json = await cachedFetch('assignment_history', () async {
      final res = await _dio.get('/mobile/assignment-history');
      return res.data['data'];
    });
    return assignmentHistoryFromJson(json);
  }

  /// GET /mobile/organization (ikut disimpan di cache untuk offline).
  Future<OrgChart> organization() async {
    final json = await cachedFetch('organization', () async {
      final res = await _dio.get('/mobile/organization');
      return res.data['data'];
    });
    return orgChartFromJson(json);
  }
}
