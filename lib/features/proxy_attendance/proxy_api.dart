import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/local_db.dart';
import '../../core/token_storage.dart';
import '../attendance/attendance_queue.dart';
import 'proxy_models.dart';

/// Panggilan API untuk absen oleh atasan (PRD 4.4).
///
/// Catatan: pengiriman absen bawahan TIDAK lewat file ini, tetapi lewat
/// antrean (AttendanceQueue) + SyncService ke
/// POST /mobile/subordinate-attendance-events.
class ProxyApi {
  /// GET /mobile/subordinates?filter=&search=&page=
  ///
  /// Halaman pertama tanpa pencarian disimpan di HP (PROXY-12). Saat offline,
  /// daftar dari HP dipakai dan pencarian dilakukan di HP.
  static Future<SubordinatePage> subordinates({
    required SubordinateFilter filter,
    String search = '',
    int page = 1,
  }) async {
    final cacheKey = 'subordinates_${filter.apiValue}';
    try {
      final res = await Api.dio.get(
        '/mobile/subordinates',
        queryParameters: {
          'filter': filter.apiValue,
          'search': search,
          'page': page,
        },
      );
      if (page == 1 && search.isEmpty) await LocalDb.saveCache(cacheKey, res.data);
      return SubordinatePage.fromJson(res.data);
    } catch (e) {
      final cached = await LocalDb.readCache(cacheKey);
      if (cached == null || page > 1) throw ApiException.from(e);
      final cachedPage = SubordinatePage.fromJson(cached);
      final keyword = search.toLowerCase();
      return SubordinatePage(
        items: cachedPage.items
            .where((s) => s.name.toLowerCase().contains(keyword) || s.nik.contains(keyword))
            .toList(),
        currentPage: 1,
        lastPage: 1,
        counts: cachedPage.counts,
      );
    }
  }

  /// Absen bawahan yang dicatat pengguna ini pada [date] (HIST-03).
  ///
  /// Gabungan dua sumber:
  ///  1. yang sudah diterima server (GET /mobile/subordinate-attendance-events),
  ///  2. yang masih di antrean HP (menunggu sinyal / ditolak).
  static Future<List<RecordedEvent>> recorded(DateTime date) async {
    List<RecordedEvent> fromServer;
    try {
      final res = await Api.dio.get(
        '/mobile/subordinate-attendance-events',
        queryParameters: {'date': Fmt.apiDate(date)},
      );
      fromServer = (res.data['data'] as List)
          .map((e) => RecordedEvent.fromJson(e))
          .toList();
    } catch (_) {
      fromServer = []; // offline: tampilkan isi antrean saja
    }

    final userId = await TokenStorage.readUserId();
    final queued = userId == null ? <QueuedEvent>[] : await AttendanceQueue.all(userId);
    final fromQueue = queued
        .where((q) => q.kind == 'proxy' && Fmt.apiDate(q.deviceTime) == Fmt.apiDate(date))
        .map((q) => RecordedEvent(
              id: q.id,
              employeeName: q.title,
              eventType: q.eventType,
              time: q.deviceTime,
              isOffline: q.isOffline,
              status: q.status == QueueStatus.rejected ? 'rejected' : 'pending',
              message: q.rejectReason,
            ));

    final all = [...fromServer, ...fromQueue];
    all.sort((a, b) => b.time.compareTo(a.time)); // terbaru di atas
    return all;
  }
}

/// Absen yang dicatat hari ini. Dimuat ulang saat antrean berubah.
final recordedTodayProvider = FutureProvider<List<RecordedEvent>>((ref) async {
  ref.watch(queueProvider);
  return ProxyApi.recorded(DateTime.now());
});
