import 'package:dio/dio.dart';

import '../domain/approval_entities.dart';
import 'approval_mapper.dart';

/// Panggilan API persetujuan oleh atasan (PRD 4.15, tahap 2).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [ApprovalRepositoryImpl].
class ApprovalRemoteDataSource {
  const ApprovalRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/approvals?status=pending|approved|rejected|all
  Future<ApprovalList> list(String status) async {
    final res = await _dio.get(
      '/mobile/approvals',
      queryParameters: {'status': status},
    );
    return approvalListFromJson(res.data['data']);
  }

  /// GET /mobile/approvals/{id}
  Future<ApprovalItem> detail(String id) async {
    final res = await _dio.get('/mobile/approvals/$id');
    return approvalItemFromJson(res.data['data']);
  }

  /// POST /mobile/approvals/{id}/decision
  /// [decision]: 'approve' atau 'reject'. Penolakan wajib [reason] (APPR-04).
  Future<void> decide(
    String id, {
    required String decision,
    String? reason,
    String? note,
  }) async {
    await _dio.post(
      '/mobile/approvals/$id/decision',
      data: {'decision': decision, 'reason': reason, 'note': note},
    );
  }

  /// POST /mobile/approvals/decide-bulk — mis. semua karyawan satu kiriman
  /// lembur. Yang gagal dilaporkan per id, sisanya tetap diproses.
  Future<BulkDecisionResult> decideBulk(
    List<String> ids, {
    required String decision,
    String? reason,
    String? note,
  }) async {
    final res = await _dio.post(
      '/mobile/approvals/decide-bulk',
      data: {'ids': ids, 'decision': decision, 'reason': reason, 'note': note},
    );
    return bulkDecisionFromJson(res.data['data']);
  }
}
