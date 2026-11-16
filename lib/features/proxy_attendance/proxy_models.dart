import '../../core/formatters.dart';

/// "Andi Saputra" → "Andi S."
String shortPersonName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.length < 2 ? name : '${parts.first} ${parts[1][0]}.';
}

/// Catatan absen bawahan hari ini (masuk atau pulang).
class SubordinateClock {
  const SubordinateClock({required this.time, required this.byName});

  final DateTime time;

  /// Nama pencatat, mis. "Budi S." (atasan) atau nama bawahan sendiri.
  final String byName;

  static SubordinateClock? fromJson(Map<String, dynamic>? j) => j == null
      ? null
      : SubordinateClock(time: parseDate(j['time'])!, byName: j['by_name'] ?? '-');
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

  String get initials => Fmt.initials(name);

  String get shortName => shortPersonName(name);

  /// Sudah lengkap untuk jenis absen ini (tidak bisa dipilih lagi).
  bool isDoneFor(String eventType) =>
      eventType == 'clock_in' ? clockIn != null : clockOut != null;

  factory Subordinate.fromJson(Map<String, dynamic> j) => Subordinate(
    id: j['id'].toString(),
    name: j['name'] ?? '',
    nik: j['nik'] ?? '',
    positionName: j['position_name'] ?? '',
    groupName: j['group_name'] ?? '',
    clockIn: SubordinateClock.fromJson(j['clock_in']),
    clockOut: SubordinateClock.fromJson(j['clock_out']),
  );
}

/// Filter daftar bawahan (pil di atas daftar).
enum SubordinateFilter {
  notClockedIn('not_clocked_in', 'Belum masuk'),
  notClockedOut('not_clocked_out', 'Belum pulang'),
  all('all', 'Semua');

  const SubordinateFilter(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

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

  /// Jumlah per filter, mis. {not_clocked_in: 8, not_clocked_out: 16, all: 24}.
  final Map<String, int> counts;

  bool get hasMore => currentPage < lastPage;

  factory SubordinatePage.fromJson(Map<String, dynamic> j) {
    final meta = j['meta'] as Map<String, dynamic>? ?? {};
    final counts = (meta['counts'] as Map? ?? {}).map(
      (k, v) => MapEntry(k.toString(), (v as num).toInt()),
    );
    return SubordinatePage(
      items: (j['data'] as List).map((e) => Subordinate.fromJson(e)).toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      counts: counts,
    );
  }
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
  final String eventType;
  final DateTime time;
  final bool isOffline;

  /// 'accepted' (terkirim), 'pending' (menunggu sinyal), 'rejected' (ditolak).
  final String status;
  final String? message;

  String get initials => Fmt.initials(employeeName);
  bool get isClockIn => eventType == 'clock_in';

  factory RecordedEvent.fromJson(Map<String, dynamic> j) => RecordedEvent(
    id: j['id'].toString(),
    employeeName: j['employee_name'] ?? '',
    eventType: j['event_type'] ?? 'clock_in',
    time: parseDate(j['time'])!,
    isOffline: j['is_offline'] == true,
    status: 'accepted',
  );
}
