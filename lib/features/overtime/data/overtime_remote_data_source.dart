import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../domain/overtime_entities.dart';
import 'overtime_mapper.dart';

/// Panggilan API lembur (PRD 4.12, desain 28 Nov 2026).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [OvertimeRepositoryImpl].
class OvertimeRemoteDataSource {
  const OvertimeRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/overtimes?month=2026-10
  Future<OvertimeMonth> month(DateTime month) async {
    final res = await _dio.get(
      '/mobile/overtimes',
      queryParameters: {'month': Fmt.apiMonth(month)},
    );
    return overtimeMonthFromJson(res.data['data']);
  }

  /// GET /mobile/overtimes/subordinate-proposals?month=2026-10
  Future<SubordinateProposals> subordinateProposals(DateTime month) async {
    final res = await _dio.get(
      '/mobile/overtimes/subordinate-proposals',
      queryParameters: {'month': Fmt.apiMonth(month)},
    );
    return subordinateProposalsFromJson(res.data['data']);
  }

  /// GET /mobile/overtimes/candidates?date=&start_time=&end_time=
  Future<OvertimeCandidates> candidates(
    DateTime date, {
    String? startTime,
    String? endTime,
  }) async {
    final res = await _dio.get(
      '/mobile/overtimes/candidates',
      queryParameters: {
        'date': Fmt.apiDate(date),
        if (startTime != null && endTime != null) ...{
          'start_time': startTime,
          'end_time': endTime,
        },
      },
    );
    return overtimeCandidatesFromJson(res.data['data']);
  }

  /// GET /mobile/overtimes/batches/{batchId}
  Future<OvertimeBatch> batch(String batchId) async {
    final res = await _dio.get('/mobile/overtimes/batches/$batchId');
    return overtimeBatchFromJson(res.data['data']);
  }

  /// POST /mobile/overtimes — jam memakai format "HH:mm".
  Future<OvertimeBatch> create(OvertimeSubmission s) async {
    final res = await _dio.post(
      '/mobile/overtimes',
      data: overtimeSubmissionToFields(s),
    );
    return overtimeBatchFromJson(res.data['data']);
  }
}
