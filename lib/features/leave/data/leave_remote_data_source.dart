import 'package:dio/dio.dart';

import '../../../shared/data/leave_request_mapper.dart';
import '../domain/leave_entities.dart';
import 'leave_mapper.dart';

/// Panggilan API izin & cuti (PRD 4.13, tahap 2).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [LeaveRepositoryImpl].
class LeaveRemoteDataSource {
  const LeaveRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/leave-summary
  Future<LeaveSummary> summary() async {
    final res = await _dio.get('/mobile/leave-summary');
    return leaveSummaryFromJson(res.data['data']);
  }

  /// GET /mobile/leave-types — jenis izin & cuti aktif, urut dari server.
  Future<List<LeaveType>> types() async {
    final res = await _dio.get('/mobile/leave-types');
    return (res.data['data'] as List)
        .map((e) => leaveTypeFromJson(e))
        .toList();
  }

  /// GET /mobile/leave-requests — riwayat pengajuan milik sendiri.
  Future<List<LeaveRequest>> requests() async {
    final res = await _dio.get('/mobile/leave-requests');
    return (res.data['data'] as List)
        .map((e) => leaveRequestFromJson(e))
        .toList();
  }

  /// GET /mobile/leave-substitutes — rekan yang bisa menjadi pengganti.
  Future<List<Substitute>> substitutes() async {
    final res = await _dio.get('/mobile/leave-substitutes');
    return (res.data['data'] as List)
        .map((e) => substituteFromJson(e))
        .toList();
  }

  /// POST /mobile/leave-requests (multipart, karena boleh ada lampiran).
  Future<void> submit(LeaveSubmission s) async {
    final form = FormData.fromMap({
      ...leaveSubmissionToFields(s),
      if (s.attachmentBytes != null)
        'attachment': MultipartFile.fromBytes(
          s.attachmentBytes!,
          filename: s.attachmentName,
        ),
    });
    await _dio.post('/mobile/leave-requests', data: form);
  }

  /// POST /mobile/leave-requests/{id}/cancel
  Future<void> cancel(String id) async {
    await _dio.post('/mobile/leave-requests/$id/cancel');
  }
}
