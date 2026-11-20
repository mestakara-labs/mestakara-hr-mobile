import '../domain/location_entities.dart';

/// JSON API → [WorkLocation].
///
/// `id` dari server berupa UUID (string). Angka boleh datang sebagai num
/// atau string (kolom desimal Laravel), keduanya diterima.
WorkLocation workLocationFromJson(Map<String, dynamic> j) => WorkLocation(
  id: j['id'].toString(),
  name: (j['name'] ?? '').toString(),
  latitude: _toDouble(j['latitude']),
  longitude: _toDouble(j['longitude']),
  radiusM: _toDouble(j['radius_m']),
);

double _toDouble(Object? v) =>
    v is num ? v.toDouble() : double.parse(v.toString());
