/// Entity absen oleh atasan (lapisan domain, Dart murni).
/// Parsing JSON ada di data/proxy_attendance_mapper.dart; teks tampilan
/// (inisial, nama singkat, label filter) di presentation/proxy_attendance_labels.dart.
library;

/// Jenis absen bawahan.
enum ProxyEventType {
  clockIn,
  clockOut;

  bool get isClockIn => this == ProxyEventType.clockIn;
}

/// Catatan absen bawahan hari ini (masuk atau pulang).
class SubordinateClock {
  const SubordinateClock({required this.time, required this.byName});

  final DateTime time;

  /// Nama pencatat, mis. "Budi S." (atasan) atau nama bawahan sendiri.
  final String byName;
}

/// Bawahan Casual yang boleh diabsenkan (GET /mobile/subordinates, PROXY-01).
class Subordinate {
  const Subordinate({
    required this.id,
    required this.name,
    required this.nik,
    required this.positionName,
    required this.groupName,
    this.clockIn,
    this.clockOut,
  });

  final String id; // employee_id
  final String name;
  final String nik;
  final String positionName;
  final String groupName; // mis. "Regu Petik A"
  final SubordinateClock? clockIn;
  final SubordinateClock? clockOut;

  /// Catatan absen untuk jenis [type] (null = belum absen).
  SubordinateClock? clockFor(ProxyEventType type) => type.isClockIn ? clockIn : clockOut;

  /// Sudah lengkap untuk jenis absen ini (tidak bisa dipilih lagi).
  bool isDoneFor(ProxyEventType type) => clockFor(type) != null;
}

/// Filter daftar bawahan (pil di atas daftar).
enum SubordinateFilter { notClockedIn, notClockedOut, all }

/// Satu halaman daftar bawahan.
class SubordinatePage {
  const SubordinatePage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.counts,
  });

  final List<Subordinate> items;
  final int currentPage;
  final int lastPage;

  /// Jumlah per filter, mis. {notClockedIn: 8, notClockedOut: 16, all: 24}.
  final Map<SubordinateFilter, int> counts;

  bool get hasMore => currentPage < lastPage;
}

/// Status absen bawahan yang dicatat atasan.
enum RecordedStatus {
  accepted, // terkirim
  pending, // menunggu sinyal
  rejected, // ditolak
}

/// Absen bawahan yang dicatat atasan ini (HIST-03).
class RecordedEvent {
  const RecordedEvent({
    required this.id,
    required this.employeeName,
    required this.eventType,
    required this.time,
    required this.isOffline,
    required this.status,
    this.message,
  });

  final String id;
  final String employeeName;
  final ProxyEventType eventType;
  final DateTime time;
  final bool isOffline;
  final RecordedStatus status;
  final String? message;

  bool get isClockIn => eventType.isClockIn;
}

/// Isian layar konfirmasi: absenkan [subordinates] dengan GPS atasan.
class ProxySubmission {
  const ProxySubmission({
    required this.recordedById,
    required this.subordinates,
    required this.eventType,
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.integrity,
  });

  /// id pengguna (atasan) yang mencatat; pemilik antrean di HP.
  final String recordedById;
  final List<Subordinate> subordinates;
  final ProxyEventType eventType;
  final double latitude;
  final double longitude;
  final double accuracyM;

  /// Hasil pemeriksaan integritas HP atasan (SEC-05), dikirim apa adanya.
  final Map<String, dynamic> integrity;
}

/// Satu absen bawahan yang akan disimpan ke antrean HP lalu dikirim.
/// Setiap bawahan mendapat UUID sendiri (ATT-06).
class ProxyEntry {
  const ProxyEntry({
    required this.id,
    required this.recordedById,
    required this.subordinate,
    required this.eventType,
    required this.time,
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.integrity,
  });

  final String id;
  final String recordedById;
  final Subordinate subordinate;
  final ProxyEventType eventType;
  final DateTime time;
  final double latitude;
  final double longitude;
  final double accuracyM;
  final Map<String, dynamic> integrity;
}

/// Jawaban server untuk satu absen yang sempat terkirim.
class ProxySendResult {
  const ProxySendResult({required this.accepted, this.message});

  /// true = diterima server. false = ditolak server.
  final bool accepted;

  /// Alasan penolakan dari server.
  final String? message;
}

/// Status hasil absen satu bawahan.
enum ProxyItemStatus {
  accepted, // diterima server
  rejected, // ditolak server (mis. sudah diabsenkan)
  waiting, // tersimpan di HP, menunggu sinyal
}

class ProxyResultItem {
  const ProxyResultItem({required this.subordinate, required this.status, this.message});

  final Subordinate subordinate;
  final ProxyItemStatus status;
  final String? message; // alasan penolakan dari server
}

/// Data hasil absen bawahan yang dikirim ke layar hasil.
class ProxyOutcome {
  const ProxyOutcome({
    required this.eventType,
    required this.time,
    required this.accuracyM,
    required this.items,
  });

  final ProxyEventType eventType;
  final DateTime time;
  final double accuracyM;
  final List<ProxyResultItem> items;

  int count(ProxyItemStatus s) => items.where((i) => i.status == s).length;
}
