import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/local_db.dart';
import 'location_models.dart';

/// Lokasi kerja dan pengecekan area.
class LocationsApi {
  /// GET /mobile/work-locations — disimpan di HP agar pengecekan area tetap
  /// jalan saat offline (ATT-04, SYNC-06).
  static Future<List<WorkLocation>> workLocations() async {
    final json = await cachedFetch('work_locations', () async {
      final res = await Api.dio.get('/mobile/work-locations');
      return res.data['data'];
    });
    return (json as List).map((e) => WorkLocation.fromJson(e)).toList();
  }

  /// Pengecekan area dengan aturan longgar (PRD 5):
  ///   valid jika (jarak ke lokasi - akurasi GPS) <= radius lokasi,
  ///   untuk salah satu lokasi kerja.
  /// Contoh: radius 100 m, jarak 120 m, akurasi 30 m → 90 m → valid.
  static AreaCheck checkArea(GpsFix fix, List<WorkLocation> locations) {
    const distance = Distance();
    WorkLocation? nearest;
    var nearestDistance = double.infinity;
    var inside = false;

    for (final loc in locations) {
      final d = distance(
        LatLng(fix.latitude, fix.longitude),
        LatLng(loc.latitude, loc.longitude),
      );
      if (d - fix.accuracyM <= loc.radiusM) inside = true;
      if (d < nearestDistance) {
        nearestDistance = d;
        nearest = loc;
      }
    }
    return AreaCheck(nearest: nearest, distanceM: nearestDistance, inside: inside);
  }
}

final workLocationsProvider = FutureProvider<List<WorkLocation>>(
  (ref) => LocationsApi.workLocations(),
);
