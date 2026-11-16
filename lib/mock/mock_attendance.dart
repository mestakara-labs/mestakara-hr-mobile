import 'package:latlong2/latlong.dart';

import '../core/formatters.dart';
import 'mock_db.dart';
import 'mock_schedule.dart';
import 'mock_server.dart';


/// Endpoint mockup: absen sendiri, beranda, lokasi kerja, waktu server.
final attendanceRoutes = [
  MockRoute('GET', '/mobile/today', _today),
  MockRoute('GET', '/mobile/server-time', (r) => MockResponse.ok({
    'now': DateTime.now().toIso8601String(),
  })),
  MockRoute('GET', '/mobile/work-locations', (r) {
    r.user;
    return MockResponse.ok(mockWorkLocations);
  }),
  MockRoute('POST', '/mobile/attendance-events', _postEvents),
  MockRoute('GET', '/mobile/attendance-history', _history),
  MockRoute('GET', '/mobile/attendance-history/{date}', _historyDetail),
];

/// Lokasi kerja kelompok "Regu Petik A".
final mockWorkLocations = [
  {
    'id': 1,
    'name': 'Kebun Blok A',
    'latitude': -6.7710,
    'longitude': 107.6105,
    'radius_m': 50,
  },
  {
    'id': 2,
    'name': 'Kebun Blok B',
    'latitude': -6.7738,
    'longitude': 107.6131,
    'radius_m': 80,
  },
];

/// Absen yang sudah diterima "server", per user per tanggal.
/// Kunci: `userId|yyyy-MM-dd|clock_in` (atau `clock_out`).
final mockRecorded = <String, Map<String, dynamic>>{};

/// Id absen yang sudah pernah diterima → jawaban yang sama (idempoten).
final _receivedById = <String, Map<String, dynamic>>{};

String recordKey(String userId, DateTime day, String eventType) =>
    '$userId|${Fmt.apiDate(day)}|$eventType';

/// GET /mobile/today
MockResponse _today(MockRequest r) {
  final user = r.user;
  final now = DateTime.now();
  final schedule = mockScheduleFor(now);
  final clockIn = mockRecorded[recordKey(user.id, now, 'clock_in')];
  final clockOut = mockRecorded[recordKey(user.id, now, 'clock_out')];
  final yesterday = now.subtract(const Duration(days: 1));

  return MockResponse.ok({
    'date': Fmt.apiDate(now),
    'server_time': now.toIso8601String(),
    'shift': schedule['is_off'] == true ? null : schedule,
    'clock_in': clockIn,
    'clock_out': clockOut,
    'month_summary': {
      'present_days': 18,
      'late_minutes': 12,
      'outside_area': 1,
    },
    'recent_events': [
      if (clockOut != null) _recent('clock_out', clockOut),
      if (clockIn != null) _recent('clock_in', clockIn),
      {
        'event_type': 'clock_out',
        'occurred_at': DateTime(yesterday.year, yesterday.month, yesterday.day, 16, 7).toIso8601String(),
        'location_name': 'Kebun Kertamanah',
        'label': 'Sesuai jadwal',
      },
      {
        'event_type': 'clock_in',
        'occurred_at': DateTime(yesterday.year, yesterday.month, yesterday.day, 6, 55).toIso8601String(),
        'location_name': 'Kebun Kertamanah',
        'label': 'Tepat waktu',
      },
    ],
  });
}

Map<String, dynamic> _recent(String type, Map<String, dynamic> rec) => {
  'event_type': type,
  'occurred_at': rec['time'],
  'location_name': rec['location_name'],
  'label': rec['label'],
};

/// POST /mobile/attendance-events
/// Body: { events: [ {id, event_type, device_time, latitude, longitude,
///         accuracy_m, device_id, is_offline, integrity, mood, note,
///         attendance_mode, field_duty} ] }
/// Jawaban: satu hasil per absen.
MockResponse _postEvents(MockRequest r) {
  final user = r.user;
  final events = (r.body['events'] as List? ?? []).cast<Map>();
  final results = events.map((e) => _acceptEvent(user, Map<String, dynamic>.from(e))).toList();
  return MockResponse.ok(results);
}

Map<String, dynamic> _acceptEvent(MockUser user, Map<String, dynamic> e) {
  final id = e['id'].toString();

  // Kiriman ulang dengan id yang sama → jawab sama, tanpa data baru.
  if (_receivedById.containsKey(id)) return _receivedById[id]!;

  final isOffline = e['is_offline'] == true;
  final deviceTime = DateTime.parse(e['device_time']).toLocal();
  // Online = waktu server, offline = jam HP (TIME-01, TIME-02).
  final occurredAt = isOffline ? deviceTime : DateTime.now();
  final eventType = e['event_type'].toString();

  Map<String, dynamic> reject(String code, String message) =>
      {'id': id, 'status': 'rejected', 'code': code, 'message': message};

  // Periode payroll bulan lalu dianggap sudah dikunci (SYNC-05).
  final now = DateTime.now();
  if (occurredAt.isBefore(DateTime(now.year, now.month, 1))) {
    return reject('period_locked', 'Ditolak: periode dikunci');
  }

  // Anti-ganda: satu masuk & satu pulang per hari (PROXY-09).
  final key = recordKey(user.id, occurredAt, eventType);
  final existing = mockRecorded[key];
  if (existing != null) {
    return reject('already_recorded',
        'Sudah absen ${eventType == 'clock_in' ? 'masuk' : 'pulang'} '
        'pukul ${Fmt.time(DateTime.parse(existing['time']))}');
  }

  // Cek area dengan aturan longgar: (jarak - akurasi) <= radius.
  final isFieldDuty = e['attendance_mode'] == 'field_duty';
  final area = _nearestLocation(
    (e['latitude'] as num).toDouble(),
    (e['longitude'] as num).toDouble(),
    (e['accuracy_m'] as num? ?? 0).toDouble(),
  );
  final isValid = isFieldDuty || area.inside;

  final label = eventType == 'clock_in'
      ? (occurredAt.hour * 60 + occurredAt.minute <= 8 * 60 + 10
          ? 'Tepat waktu'
          : 'Terlambat ${occurredAt.hour * 60 + occurredAt.minute - 8 * 60} mnt')
      : 'Sesuai jadwal';

  final record = {
    'time': occurredAt.toIso8601String(),
    'label': label,
    'location_name': isFieldDuty ? 'Dinas luar' : area.name,
    'is_valid': isValid,
    'is_offline': isOffline,
    'mood': e['mood'],
    'received_at': DateTime.now().toIso8601String(),
    'latitude': e['latitude'],
    'longitude': e['longitude'],
    'accuracy_m': e['accuracy_m'],
    'distance_m': area.distance.round(),
    'is_field_duty': isFieldDuty,
  };
  mockRecorded[key] = record;

  final result = {
    'id': id,
    'status': 'accepted',
    'occurred_at': occurredAt.toIso8601String(),
    'is_valid': isValid,
    'invalid_reason': isValid ? null : 'di luar area',
    'work_location_name': area.name,
    'distance_m': area.distance.round(),
    'attendance_label': label,
    'needs_approval': isFieldDuty,
  };
  _receivedById[id] = result;
  return result;
}

({String name, double distance, bool inside}) _nearestLocation(
  double lat,
  double lng,
  double accuracy,
) {
  const calc = Distance();
  var best = (name: '', distance: double.infinity, inside: false);
  for (final loc in mockWorkLocations) {
    final d = calc(
      LatLng(lat, lng),
      LatLng(loc['latitude'] as double, loc['longitude'] as double),
    );
    if (d < best.distance) {
      best = (
        name: loc['name'] as String,
        distance: d,
        inside: d - accuracy <= (loc['radius_m'] as num),
      );
    }
  }
  return best;
}

// =================================================== riwayat absen (HIST-01)

/// Satu hari riwayat contoh untuk [user]. Polanya tetap (berdasarkan nomor
/// tanggal) agar tampilan selalu sama setiap dibuka.
/// Mengembalikan null untuk hari yang belum terjadi / belum ada absen.
Map<String, dynamic>? _mockDay(MockUser user, DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (day.isAfter(today)) return null;

  final schedule = mockScheduleFor(day);
  final base = {
    'date': Fmt.apiDate(day),
    'shift_label': schedule['is_off'] == true ? 'Libur' : 'Shift Pagi · 08.00–16.00',
  };

  // Hari ini: ambil dari absen yang benar-benar dikirim lewat aplikasi.
  if (day == today) {
    final inRec = mockRecorded[recordKey(user.id, day, 'clock_in')];
    final outRec = mockRecorded[recordKey(user.id, day, 'clock_out')];
    if (inRec == null && outRec == null) return null;
    final recs = [inRec, outRec].whereType<Map<String, dynamic>>();
    return {
      ...base,
      'code': 'K',
      'code_label': 'Kerja',
      'clock_in': inRec?['time'],
      'clock_out': outRec?['time'],
      'flags': [
        if (recs.any((r) => r['is_valid'] == false)) 'outside_area',
        if (recs.any((r) => r['is_offline'] == true)) 'offline',
        if (recs.any((r) => r['is_field_duty'] == true)) 'field_duty',
      ],
      'late_minutes': 0,
      'recorded_by': 'Diri sendiri',
      'note': null,
      'events': [
        if (inRec != null) _eventFromRecord('clock_in', inRec),
        if (outRec != null) _eventFromRecord('clock_out', outRec),
      ],
    };
  }

  if (schedule['is_off'] == true) {
    return {
      ...base,
      'code': 'L',
      'code_label': 'Libur',
      'flags': <String>[],
      'note': schedule['holiday_name'],
      'events': [],
    };
  }

  final n = day.day;
  if (n % 11 == 5) {
    return {
      ...base,
      'code': 'S',
      'code_label': 'Sakit',
      'flags': <String>[],
      'recorded_by': 'Admin SDM',
      'note': 'Diinput Admin SDM',
      'events': [],
    };
  }

  final late = n % 7 == 5;
  final outside = n % 9 == 1;
  final offline = n % 9 == 3;
  final bySupervisor = n % 9 == 2;
  final clockIn = late
      ? DateTime(day.year, day.month, day.day, 8, 14)
      : DateTime(day.year, day.month, day.day, 7, 45 + (n * 7) % 15);
  final clockOut = DateTime(day.year, day.month, day.day, 16, 2 + n % 6);
  final loc = mockWorkLocations.first;

  Map<String, dynamic> event(String type, DateTime t, {bool valid = true, bool off = false}) => {
    'event_type': type,
    'occurred_at': t.toIso8601String(),
    'received_at': (off ? t.add(const Duration(hours: 1, minutes: 15)) : t).toIso8601String(),
    'is_offline': off,
    'is_valid': valid,
    'location_name': 'Blok A',
    'distance_m': valid ? 18 + n % 20 : 132,
    'accuracy_m': 8 + n % 5,
    'latitude': (loc['latitude'] as double) + (valid ? 0.0001 : 0.0011),
    'longitude': (loc['longitude'] as double) + (valid ? 0.0001 : 0.0004),
    'work_location': loc,
    'by_supervisor': bySupervisor,
  };

  return {
    ...base,
    'code': 'K',
    'code_label': 'Kerja',
    'clock_in': clockIn.toIso8601String(),
    'clock_out': clockOut.toIso8601String(),
    'flags': [
      if (outside) 'outside_area',
      if (offline) 'offline',
      if (bySupervisor) 'by_supervisor',
    ],
    'late_minutes': late ? 14 : 0,
    'recorded_by': bySupervisor ? 'Atasan · ${user.supervisorName}' : 'Diri sendiri',
    'note': (outside || offline) ? 'Absen bertanda (luar area/offline) ditinjau Admin SDM.' : null,
    'events': [
      event('clock_in', clockIn, valid: !outside),
      event('clock_out', clockOut, off: offline),
    ],
  };
}

Map<String, dynamic> _eventFromRecord(String type, Map<String, dynamic> rec) => {
  'event_type': type,
  'occurred_at': rec['time'],
  'received_at': rec['received_at'],
  'is_offline': rec['is_offline'],
  'is_valid': rec['is_valid'],
  'location_name': rec['location_name'],
  'distance_m': rec['distance_m'],
  'accuracy_m': rec['accuracy_m'],
  'latitude': rec['latitude'],
  'longitude': rec['longitude'],
  'work_location': mockWorkLocations.first,
  'by_supervisor': false,
};

/// GET /mobile/attendance-history?month=2026-10
MockResponse _history(MockRequest r) {
  final user = r.user;
  final now = DateTime.now();
  final month = DateTime.tryParse('${r.query['month']}-01') ?? DateTime(now.year, now.month, 1);

  final days = <Map<String, dynamic>>[];
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  for (var d = lastDay; d >= 1; d--) {
    final day = _mockDay(user, DateTime(month.year, month.month, d));
    if (day != null) days.add(day..remove('events'));
  }

  int count(String code) => days.where((d) => d['code'] == code).length;
  int flag(String f) => days.where((d) => (d['flags'] as List).contains(f)).length;
  final worked = count('K');
  final active = days.where((d) => d['code'] != 'L').length;

  return MockResponse.ok({
    'summary': {
      'attendance_rate': active == 0 ? 0 : (worked / active * 1000).round() / 10,
      'worked_days': worked,
      'active_days': active,
      'counts': {
        'K': worked,
        'I': count('I'),
        'S': count('S'),
        'C': count('C'),
        'M': count('M'),
        'L': count('L'),
      },
      'outside_area': flag('outside_area'),
      'offline': flag('offline'),
      'by_supervisor': flag('by_supervisor'),
    },
    'days': days,
  });
}

/// GET /mobile/attendance-history/2026-10-28
MockResponse _historyDetail(MockRequest r) {
  final user = r.user;
  final date = DateTime.tryParse(r.params['date'] ?? '');
  final day = date == null ? null : _mockDay(user, date);
  if (day == null) return MockResponse.error(404, 'Belum ada absen pada tanggal ini.');

  final events = (day['events'] as List).cast<Map<String, dynamic>>();
  DateTime? at(String type) {
    for (final e in events) {
      if (e['event_type'] == type) return DateTime.parse(e['occurred_at']);
    }
    return null;
  }

  final inAt = at('clock_in');
  final outAt = at('clock_out');
  return MockResponse.ok({
    ...day,
    'work_minutes': inAt != null && outAt != null ? outAt.difference(inAt).inMinutes : 0,
    'early_leave_minutes': 0,
  });
}
