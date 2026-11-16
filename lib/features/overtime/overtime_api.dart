import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import 'overtime_models.dart';

/// Panggilan API lembur (PRD 4.12).
class OvertimeApi {
  /// GET /mobile/overtimes?month=2026-10
  static Future<OvertimeMonth> month(DateTime month) async {
    final res = await Api.dio.get(
      '/mobile/overtimes',
      queryParameters: {'month': Fmt.apiMonth(month)},
    );
    return OvertimeMonth.fromJson(res.data['data']);
  }

  /// POST /mobile/overtimes — catat lembur, lalu menunggu persetujuan
  /// atasan (OT-03). Jam memakai format "HH:mm".
  static Future<void> create({
    required DateTime date,
    required String startTime,
    required String endTime,
    required String description,
  }) async {
    try {
      await Api.dio.post(
        '/mobile/overtimes',
        data: {
          'date': Fmt.apiDate(date),
          'start_time': startTime,
          'end_time': endTime,
          'description': description,
        },
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

/// Rekap lembur per bulan. Kunci: tanggal 1 bulan yang dipilih.
final overtimeMonthProvider = FutureProvider.autoDispose.family<OvertimeMonth, DateTime>(
  (ref, month) => OvertimeApi.month(month),
);
