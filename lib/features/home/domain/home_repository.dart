import '../../../core/domain/result.dart';
import 'home_entities.dart';

/// Kontrak data beranda. Implementasi: data/home_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class HomeRepository {
  /// GET /mobile/today — jika offline, pakai data terakhir
  /// ([TodayInfo.fromCache] = true).
  Future<Result<TodayInfo>> today();

  /// GET /mobile/schedules untuk [monday] s.d. [sunday], cache saat offline.
  Future<Result<List<WeekDay>>> week(DateTime monday, DateTime sunday);

  /// GET /mobile/subordinates — hanya dibaca jumlahnya (meta.counts),
  /// cache saat offline.
  Future<Result<SubordinateCounts>> subordinateCounts();
}
