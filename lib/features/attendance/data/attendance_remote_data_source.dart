import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../../../core/local_db.dart';
import '../domain/attendance_entities.dart';
import 'attendance_mapper.dart';

/// Panggilan API absen sendiri & pengiriman antrean absen.
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh AttendanceRepositoryImpl.
class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._dio);

  final Dio _dio;

  /// Shift hari ini dari GET /mobile/today (atau cache saat offline).
  /// null = hari ini libur / tidak ada jadwal.
  Future<ShiftInfo?> todayShift() async {
    final json = await cachedFetch('today', () async {
      final res = await _dio.get('/mobile/today');
      return res.data['data'];
    });
    final shift = json['shift'];
    return shift == null ? null : shiftInfoFromJson(shift);
  }

  /// GET /mobile/attendance-history?month=2026-10 (HIST-01).
  Future<HistoryMonth> history(String month) async {
    final json = await cachedFetch('history_$month', () async {
      final res = await _dio.get('/mobile/attendance-history', queryParameters: {'month': month});
      return res.data['data'];
    });
    return historyMonthFromJson(json);
  }

  /// GET /mobile/attendance-history/2026-10-28
  Future<HistoryDetail> historyDetail(String date) async {
    final res = await _dio.get('/mobile/attendance-history/$date');
    return historyDetailFromJson(res.data['data']);
  }

  /// POST {events: [payload…]} ke endpoint sesuai [kind]; jawabannya satu
  /// hasil per absen.
  Future<List<SyncResult>> sendEvents(String kind, List<QueuedEvent> events) async {
    final res = await _dio.post(
      endpointFor(kind),
      data: {
        'events': [
          // device_time ditulis ulang dengan offset: antrean dari versi
          // lama menyimpannya tanpa offset (dibaca server sebagai UTC).
          for (final e in events)
            {...e.payload, 'device_time': Fmt.apiDateTime(e.deviceTime)},
        ],
      },
    );
    return (res.data['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(syncResultFromJson)
        .toList();
  }

  /// Absen sendiri dan absen oleh atasan memakai endpoint berbeda.
  static String endpointFor(String kind) => kind == queueKindProxy
      ? '/mobile/subordinate-attendance-events'
      : '/mobile/attendance-events';
}
