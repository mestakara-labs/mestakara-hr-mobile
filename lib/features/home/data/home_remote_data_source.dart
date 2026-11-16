import 'package:dio/dio.dart';

import '../../../core/formatters.dart';
import '../../../core/local_db.dart';
import '../domain/home_entities.dart';
import 'home_mapper.dart';

/// Panggilan API beranda. Jawaban disimpan di HP untuk dipakai saat offline.
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [HomeRepositoryImpl].
class HomeRemoteDataSource {
  const HomeRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/today — jika offline, pakai data terakhir.
  Future<TodayInfo> today() async {
    try {
      final res = await _dio.get('/mobile/today');
      final data = res.data['data'] as Map<String, dynamic>;
      await LocalDb.saveCache('today', data);
      return todayInfoFromJson(data);
    } catch (e) {
      final cached = await LocalDb.readCache('today');
      if (cached == null) rethrow;
      return todayInfoFromJson(cached, fromCache: true);
    }
  }

  /// GET /mobile/schedules untuk Senin–Minggu pekan ini.
  Future<List<WeekDay>> week(DateTime monday, DateTime sunday) async {
    final key = 'schedule_week_${Fmt.apiDate(monday)}';
    final json = await cachedFetch(key, () async {
      final res = await _dio.get(
        '/mobile/schedules',
        queryParameters: {'from': Fmt.apiDate(monday), 'to': Fmt.apiDate(sunday)},
      );
      return res.data['data'];
    });
    return weekDaysFromJson(json);
  }

  /// GET /mobile/subordinates — hanya dibaca jumlahnya (meta.counts).
  Future<SubordinateCounts> subordinateCounts() async {
    final json = await cachedFetch('subordinate_counts', () async {
      final res = await _dio.get('/mobile/subordinates', queryParameters: {'page': 1});
      return res.data['meta']['counts'];
    });
    return subordinateCountsFromJson(json);
  }
}
