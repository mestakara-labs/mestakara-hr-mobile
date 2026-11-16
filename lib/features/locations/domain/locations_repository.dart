import '../../../core/domain/result.dart';
import 'location_entities.dart';

/// Kontrak data lokasi kerja. Implementasi: data/locations_repository_impl.dart.
abstract interface class LocationsRepository {
  /// Lokasi kerja kelompok karyawan; tersimpan di HP agar pengecekan area
  /// tetap jalan saat offline (ATT-04, SYNC-06).
  Future<Result<List<WorkLocation>>> workLocations();
}
