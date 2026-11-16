import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/local_db.dart';
import 'attendance_models.dart';

/// Panggilan API absen sendiri. (Pengiriman absen ada di sync_service.dart.)
class AttendanceApi {
  /// Shift hari ini dari GET /mobile/today (atau cache saat offline).
  /// null = hari ini libur / tidak ada jadwal.
  static Future<ShiftInfo?> todayShift() async {
    final json = await cachedFetch('today', () async {
      final res = await Api.dio.get('/mobile/today');
      return res.data['data'];
    });
    final shift = json['shift'];
    return shift == null ? null : ShiftInfo.fromJson(shift);
  }

  /// GET /mobile/attendance-history?month=2026-10 (HIST-01).
  static Future<HistoryMonth> history(String month) async {
    final json = await cachedFetch('history_$month', () async {
      final res = await Api.dio.get('/mobile/attendance-history', queryParameters: {'month': month});
      return res.data['data'];
    });
    return HistoryMonth.fromJson(json);
  }

  /// GET /mobile/attendance-history/2026-10-28
  static Future<HistoryDetail> historyDetail(String date) async {
    try {
      final res = await Api.dio.get('/mobile/attendance-history/$date');
      return HistoryDetail.fromJson(res.data['data']);
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

/// Shift hari ini untuk layar absen.
final clockShiftProvider = FutureProvider.autoDispose<ShiftInfo?>(
  (ref) => AttendanceApi.todayShift(),
);

/// Riwayat per bulan. Kunci: "2026-10".
final historyProvider = FutureProvider.autoDispose.family<HistoryMonth, String>(
  (ref, month) => AttendanceApi.history(month),
);

/// Detail riwayat per tanggal. Kunci: "2026-10-28".
final historyDetailProvider = FutureProvider.autoDispose.family<HistoryDetail, String>(
  (ref, date) => AttendanceApi.historyDetail(date),
);
