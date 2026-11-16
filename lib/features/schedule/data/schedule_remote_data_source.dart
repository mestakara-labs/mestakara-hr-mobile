import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../../../core/local_db.dart';
import '../domain/schedule_entities.dart';
import 'schedule_mapper.dart';

/// Jadwal shift (SCH-01). Disimpan di HP untuk dipakai saat offline (SYNC-06).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [ScheduleRepositoryImpl].
class ScheduleRemoteDataSource {
  const ScheduleRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/schedules?from=yyyy-MM-dd&to=yyyy-MM-dd
  Future<ScheduleRange> range(DateTime from, DateTime to) async {
    final f = Fmt.apiDate(from);
    final t = Fmt.apiDate(to);
    final json = await cachedFetch('schedules_${f}_$t', () async {
      final res = await _dio.get('/mobile/schedules', queryParameters: {'from': f, 'to': t});
      return res.data['data'];
    });
    return scheduleRangeFromJson(json);
  }
}
