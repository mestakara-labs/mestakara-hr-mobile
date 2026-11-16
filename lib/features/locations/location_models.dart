/// Lokasi kerja (titik + radius) dari kelompok kerja karyawan (ATT-04).
class WorkLocation {
  const WorkLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusM,
  });

  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusM;

  factory WorkLocation.fromJson(Map<String, dynamic> j) => WorkLocation(
    id: j['id'] as int,
    name: j['name'] as String,
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    radiusM: (j['radius_m'] as num).toDouble(),
  );
}

/// Titik GPS hasil pengambilan lokasi.
class GpsFix {
  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.isMocked,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;

  /// true jika Android menandai lokasi berasal dari aplikasi pemalsu (SEC-02).
  final bool isMocked;
}

/// Hasil pengecekan area (pratinjau di HP — server tetap yang memutuskan).
class AreaCheck {
  const AreaCheck({required this.nearest, required this.distanceM, required this.inside});

  /// Lokasi kerja terdekat (null jika daftar lokasi kosong).
  final WorkLocation? nearest;

  /// Jarak ke lokasi terdekat, meter.
  final double distanceM;

  /// true jika (jarak - akurasi) <= radius.
  final bool inside;
}
