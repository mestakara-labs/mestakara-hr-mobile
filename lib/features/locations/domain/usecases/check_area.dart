import 'package:latlong2/latlong.dart';

import '../location_entities.dart';

/// Pengecekan area dengan aturan longgar (PRD 5):
///   valid jika (jarak ke lokasi - akurasi GPS) <= radius lokasi,
///   untuk salah satu lokasi kerja.
/// Contoh: radius 100 m, jarak 120 m, akurasi 30 m → 90 m → valid.
///
/// Hanya pratinjau di HP; server tetap yang memutuskan.
AreaCheck checkArea(GpsFix fix, List<WorkLocation> locations) {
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
