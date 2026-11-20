import '../core/formatters.dart';
import 'mock_server.dart';

/// Endpoint mockup: jadwal shift (SCH-01, SYNC-06).
final scheduleRoutes = [
  MockRoute('GET', '/mobile/schedules', _schedules),
];

/// Hari libur contoh.
final mockHolidays = {
  '2026-12-24': ('Cuti Bersama Hari Raya Natal', 'Cuti Bersama'),
  '2026-12-25': ('Hari Raya Natal', 'Libur Nasional'),
  '2027-01-01': ('Tahun Baru 2027 Masehi', 'Libur Nasional'),
};

/// Jadwal satu hari. Aturan contoh: Senin–Jumat shift Pagi, Sabtu–Minggu
/// dan hari libur = Libur.
Map<String, dynamic> mockScheduleFor(DateTime day) {
  final key = Fmt.apiDate(day);
  final holiday = mockHolidays[key];
  final isOff = day.weekday >= DateTime.saturday || holiday != null;
  if (isOff) {
    return {
      'date': key,
      'shift_code': 'L',
      'shift_name': 'Libur',
      'is_off': true,
      'holiday_name': holiday?.$1,
    };
  }
  return {
    'date': key,
    'shift_code': 'P',
    'shift_name': 'Pagi',
    'start_time': '08:00',
    'end_time': '16:00',
    'checkin_open': '07:30',
    'checkin_close': '16:00', // jendela masuk = sampai selesai shift
    'on_time_until': '08:10', // lewat ini dihitung terlambat
    'checkout_open': '16:00',
    'checkout_close': '20:00',
    'late_tolerance_minutes': 10,
    'is_off': false,
  };
}

/// GET /mobile/schedules?from=2026-11-01&to=2026-11-30
MockResponse _schedules(MockRequest r) {
  r.user;
  final now = DateTime.now();
  final from = DateTime.tryParse('${r.query['from']}') ??
      DateTime(now.year, now.month, 1);
  final to = DateTime.tryParse('${r.query['to']}') ??
      DateTime(now.year, now.month + 1, 0);

  final items = <Map<String, dynamic>>[];
  for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
    items.add(mockScheduleFor(d));
  }

  final upcoming = mockHolidays.entries
      .where((e) => DateTime.parse(e.key).isAfter(now))
      .map((e) => {'date': e.key, 'name': e.value.$1, 'type': e.value.$2})
      .toList();

  return MockResponse.ok({
    'work_group': {
      'name': 'Regu Petik A',
      'locations': ['Blok A', 'Blok B'],
    },
    'items': items,
    'holidays': upcoming,
  });
}
