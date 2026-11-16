import '../domain/location_entities.dart';

/// JSON API → [WorkLocation].
WorkLocation workLocationFromJson(Map<String, dynamic> j) => WorkLocation(
  id: j['id'] as int,
  name: j['name'] as String,
  latitude: (j['latitude'] as num).toDouble(),
  longitude: (j['longitude'] as num).toDouble(),
  radiusM: (j['radius_m'] as num).toDouble(),
);
