import '../core/formatters.dart';
import 'mock_server.dart';

/// Endpoint mockup: lembur (tahap 2, PRD 4.12).
final overtimeRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/overtimes', _list),
  MockRoute('POST', '/mobile/overtimes', _create),
];

/// Upah lembur per jam (contoh).
const _ratePerHour = 45033;

/// Catatan lembur yang ditambah lewat aplikasi selama mockup berjalan.
final _created = <Map<String, dynamic>>[];

/// Catatan contoh untuk bulan [month]: tanggal 14, 21, 28.
List<Map<String, dynamic>> _samplesFor(DateTime month) {
  Map<String, dynamic> item(int day, String start, String end, int hours, String note, String source) {
    final date = DateTime(month.year, month.month, day);
    return {
      'id': 'ot-${Fmt.apiDate(date)}',
      'date': Fmt.apiDate(date),
      'start_time': start,
      'end_time': end,
      'hours': hours,
      'description': note,
      'type': 'Reguler',
      'source': source, // mobile | admin | system
      'status': 'approved', // pending | approved | rejected
    };
  }

  return [
    item(28, '16:00', '19:00', 3, 'Rekap data absensi dan daftar upah akhir bulan', 'mobile'),
    item(21, '16:00', '18:00', 2, 'Verifikasi berkas usulan mutasi & penempatan', 'admin'),
    item(14, '16:00', '17:00', 1, 'Input usulan penambahan karyawan Casual', 'system'),
  ];
}

/// GET /mobile/overtimes?month=2026-10
MockResponse _list(MockRequest r) {
  r.user;
  final now = DateTime.now();
  final month = DateTime.tryParse('${r.query['month']}-01') ?? DateTime(now.year, now.month, 1);
  final key = Fmt.apiMonth(month);

  final items = [
    ..._created.where((e) => (e['date'] as String).startsWith(key)),
    // Data contoh hanya untuk tanggal yang sudah lewat.
    ..._samplesFor(month).where((e) => DateTime.parse(e['date'] as String).isBefore(now)),
  ]..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));

  final approvedHours = items
      .where((e) => e['status'] == 'approved')
      .fold<int>(0, (a, e) => a + (e['hours'] as num).round());

  return MockResponse.ok({
    'month': key,
    'summary': {
      'total_hours': items.fold<num>(0, (a, e) => a + (e['hours'] as num)),
      'count': items.length,
      'max_hours_per_day': 4,
      'max_hours_per_week': 18,
      'estimated_pay': approvedHours * _ratePerHour,
    },
    // Keterangan aturan dari pengaturan server (OT-04).
    'rules_note': 'Kelipatan 30 menit · keterangan wajib diisi · Lembur DW mulai 17.00',
    'items': items,
  });
}

/// POST /mobile/overtimes
/// Body: { date, start_time, end_time, description }
MockResponse _create(MockRequest r) {
  r.user;
  final b = r.body;
  final description = (b['description'] ?? '').toString().trim();
  if (description.isEmpty) {
    return MockResponse.error(422, 'Keterangan lembur wajib diisi.');
  }
  int toMinutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  final minutes = toMinutes(b['end_time']) - toMinutes(b['start_time']);
  if (minutes <= 0) {
    return MockResponse.error(422, 'Jam selesai harus setelah jam mulai.');
  }
  if (minutes > 4 * 60) {
    return MockResponse.error(422, 'Lembur maksimal 4 jam per hari.');
  }

  final item = {
    'id': 'ot-new-${_created.length + 1}',
    'date': b['date'],
    'start_time': b['start_time'],
    'end_time': b['end_time'],
    'hours': minutes / 60,
    'description': description,
    'type': 'Reguler',
    'source': 'mobile',
    'status': 'pending', // menunggu persetujuan atasan (OT-03)
  };
  _created.add(item);
  return MockResponse.ok(item);
}
