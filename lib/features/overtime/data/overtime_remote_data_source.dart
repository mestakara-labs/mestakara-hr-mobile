import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../domain/overtime_entities.dart';
import 'overtime_mapper.dart';

/// Panggilan API lembur (PRD 4.12).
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

  /// POST /mobile/overtimes — jam memakai format "HH:mm".
  Future<void> create(OvertimeSubmission s) async {
    await _dio.post('/mobile/overtimes', data: overtimeSubmissionToFields(s));
  }
}
