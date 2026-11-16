import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import 'leave_models.dart';

/// Panggilan API izin & cuti (PRD 4.13, tahap 2).
class LeaveApi {
  /// GET /mobile/leave-summary
  static Future<LeaveSummary> summary() async {
    final res = await Api.dio.get('/mobile/leave-summary');
    return LeaveSummary.fromJson(res.data['data']);
  }

  /// GET /mobile/leave-requests — riwayat pengajuan milik sendiri.
  static Future<List<LeaveRequest>> requests() async {
    final res = await Api.dio.get('/mobile/leave-requests');
    return (res.data['data'] as List)
        .map((e) => LeaveRequest.fromJson(e))
        .toList();
  }

  /// GET /mobile/leave-substitutes — rekan yang bisa menjadi pengganti.
  static Future<List<Substitute>> substitutes() async {
    final res = await Api.dio.get('/mobile/leave-substitutes');
    return (res.data['data'] as List)
        .map((e) => Substitute.fromJson(e))
        .toList();
  }

  /// POST /mobile/leave-requests (multipart, karena boleh ada lampiran).
  ///
  /// [kind]: 'leave' (cuti) atau 'permit' (izin).
  /// [startTime]/[endTime] hanya untuk izin per jam, format '08:00'.
  static Future<void> submit({
    required String kind,
    required String type,
    required DateTime startDate,
    required DateTime endDate,
    required bool allDay,
    required String reason,
    String? startTime,
    String? endTime,
    String? substituteId,
    String? phone,
    List<int>? attachmentBytes,
    String? attachmentName,
  }) async {
    final form = FormData.fromMap({
      'kind': kind,
      'type': type,
      'start_date': Fmt.apiDate(startDate),
      'end_date': Fmt.apiDate(endDate),
      'all_day': allDay ? '1' : '0',
      'reason': reason,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (substituteId != null) 'substitute_id': substituteId,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (attachmentBytes != null)
        'attachment': MultipartFile.fromBytes(
          attachmentBytes,
          filename: attachmentName,
        ),
    });
    try {
      await Api.dio.post('/mobile/leave-requests', data: form);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// POST /mobile/leave-requests/{id}/cancel — hanya yang masih menunggu (LEAVE-06).
  static Future<void> cancel(String id) async {
    try {
      await Api.dio.post('/mobile/leave-requests/$id/cancel');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final leaveSummaryProvider = FutureProvider.autoDispose(
  (ref) => LeaveApi.summary(),
);
final leaveRequestsProvider = FutureProvider.autoDispose(
  (ref) => LeaveApi.requests(),
);
final substitutesProvider = FutureProvider.autoDispose(
  (ref) => LeaveApi.substitutes(),
);
