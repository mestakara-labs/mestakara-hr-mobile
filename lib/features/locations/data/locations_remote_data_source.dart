import 'package:dio/dio.dart';

import '../../../core/local_db.dart';
import '../domain/location_entities.dart';
import 'locations_mapper.dart';

/// Panggilan API lokasi kerja.
class LocationsRemoteDataSource {
  const LocationsRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/work-locations — hasil terakhir disimpan di SQLite
  /// (cachedFetch) agar pengecekan area tetap jalan saat offline.
  Future<List<WorkLocation>> workLocations() async {
    final json = await cachedFetch('work_locations', () async {
      final res = await _dio.get('/mobile/work-locations');
      return res.data['data'];
    });
    return (json as List).map((e) => workLocationFromJson(e)).toList();
  }
}
