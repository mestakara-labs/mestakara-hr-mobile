import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../../../core/local_db.dart';
import '../domain/proxy_attendance_entities.dart';
import 'proxy_attendance_mapper.dart';

/// Panggilan API untuk absen oleh atasan (PRD 4.4).
///
/// Catatan: pengiriman absen bawahan TIDAK lewat file ini, tetapi lewat
/// antrean absen (AttendanceQueueRepository) + SyncQueue milik fitur absensi ke
/// POST /mobile/subordinate-attendance-events
/// (lihat proxy_attendance_queue_data_source.dart).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh ProxyAttendanceRepositoryImpl.
class ProxyAttendanceRemoteDataSource {
  const ProxyAttendanceRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/subordinates?filter=&search=&page=
  ///
  /// Halaman pertama tanpa pencarian disimpan di HP (PROXY-12). Saat offline,
  /// daftar dari HP dipakai dan pencarian dilakukan di HP.
  Future<SubordinatePage> subordinates({
    required SubordinateFilter filter,
    String search = '',
    int page = 1,
  }) async {
    final apiFilter = subordinateFilterToApi(filter);
    final cacheKey = 'subordinates_$apiFilter';
    try {
      final res = await _dio.get(
        '/mobile/subordinates',
        queryParameters: {
          'filter': apiFilter,
          'search': search,
          'page': page,
        },
      );
      if (page == 1 && search.isEmpty) await LocalDb.saveCache(cacheKey, res.data);
      return subordinatePageFromJson(res.data);
    } catch (e) {
      final cached = await LocalDb.readCache(cacheKey);
      if (cached == null || page > 1) rethrow;
      final cachedPage = subordinatePageFromJson(cached);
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

  /// GET /mobile/subordinate-attendance-events?date= — absen bawahan yang
  /// sudah diterima server (HIST-03).
  Future<List<RecordedEvent>> recorded(DateTime date) async {
    final res = await _dio.get(
      '/mobile/subordinate-attendance-events',
      queryParameters: {'date': Fmt.apiDate(date)},
    );
    return (res.data['data'] as List).map((e) => recordedEventFromJson(e)).toList();
  }
}
