import '../../../core/domain/result.dart';
import 'proxy_attendance_entities.dart';

/// Kontrak data absen oleh atasan (PRD 4.4). Implementasi:
/// data/proxy_attendance_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class ProxyAttendanceRepository {
  /// GET /mobile/subordinates?filter=&search=&page=
  ///
  /// Halaman pertama tanpa pencarian disimpan di HP (PROXY-12). Saat offline,
  /// daftar dari HP dipakai dan pencarian dilakukan di HP.
  Future<Result<SubordinatePage>> subordinates({
    required SubordinateFilter filter,
    String search = '',
    int page = 1,
  });

  /// Absen bawahan yang dicatat pengguna ini pada [date] (HIST-03):
  /// yang sudah diterima server ditambah yang masih di antrean HP.
  /// Terbaru di atas.
  Future<Result<List<RecordedEvent>>> recorded(DateTime date);

  /// Simpan [entries] ke antrean HP lalu langsung coba kirim.
  ///
  /// Mengembalikan jawaban server per id absen. Absen yang belum sempat
  /// terkirim (tidak ada sinyal) tidak ada di hasil — tetap "menunggu".
  Future<Result<Map<String, ProxySendResult>>> submit(List<ProxyEntry> entries);
}
