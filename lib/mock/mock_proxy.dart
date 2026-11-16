import '../core/formatters.dart';
import 'mock_server.dart';

/// Endpoint mockup: absen oleh atasan (PROXY).
final proxyRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/subordinates', _subordinates),
  MockRoute('POST', '/mobile/subordinate-attendance-events', _postEvents),
  MockRoute('GET', '/mobile/subordinate-attendance-events', _recorded),
];

/// 24 bawahan Casual contoh (seluruh keturunan, PROXY-01).
final _people = <Map<String, String>>[
  for (final (i, s) in [
    ('Andi Saputra', 'Pemetik Teh', 'Regu Petik A'),
    ('Rina Marlina', 'Pemetik Teh', 'Regu Petik A'),
    ('Dedi Kurnia', 'Pemetik Teh', 'Regu Petik B'),
    ('Yusuf Hidayat', 'Perawat Kebun', 'Regu Rawat'),
    ('Lina Nurhayati', 'Pemandu', 'Regu Wisata'),
    ('Sari Wulandari', 'Pemetik Teh', 'Regu Petik A'),
    ('Asep Sunandar', 'Pemetik Teh', 'Regu Petik A'),
    ('Euis Komariah', 'Pemetik Teh', 'Regu Petik A'),
    ('Ujang Saepudin', 'Pemetik Teh', 'Regu Petik B'),
    ('Neng Rohaeti', 'Pemetik Teh', 'Regu Petik B'),
    ('Cecep Supriatna', 'Perawat Kebun', 'Regu Rawat'),
    ('Iis Sumiati', 'Pemetik Teh', 'Regu Petik B'),
    ('Dadang Hermawan', 'Perawat Kebun', 'Regu Rawat'),
    ('Yayah Rokayah', 'Pemetik Teh', 'Regu Petik A'),
    ('Enjang Mulyana', 'Pemandu', 'Regu Wisata'),
    ('Popon Sopiah', 'Pemetik Teh', 'Regu Petik B'),
    ('Agus Salim', 'Perawat Kebun', 'Regu Rawat'),
    ('Tati Sumarni', 'Pemetik Teh', 'Regu Petik A'),
    ('Wahyu Nugraha', 'Pemandu', 'Regu Wisata'),
    ('Imas Masitoh', 'Pemetik Teh', 'Regu Petik B'),
    ('Rudi Setiawan', 'Perawat Kebun', 'Regu Rawat'),
    ('Nining Kurniasih', 'Pemetik Teh', 'Regu Petik A'),
    ('Hendra Gunawan', 'Pemandu', 'Regu Wisata'),
    ('Siti Aminah', 'Pemetik Teh', 'Regu Petik B'),
  ].indexed)
    {
      'id': 'e${i + 1}',
      'name': s.$1,
      'nik': '20260102${(i + 1).toString().padLeft(2, '0')}',
      'position_name': s.$2,
      'group_name': s.$3,
    },
];

/// Absen bawahan yang sudah diterima "server".
/// Kunci: `employeeId|yyyy-MM-dd|clock_in` (atau `clock_out`).
final _records = <String, Map<String, dynamic>>{};

/// Id absen yang sudah diterima → jawaban yang sama (idempoten).
final _receivedById = <String, Map<String, dynamic>>{};

String _key(String employeeId, DateTime day, String type) =>
    '$employeeId|${Fmt.apiDate(day)}|$type';

/// Data awal: Sari Wulandari sudah diabsen masuk oleh Budi S. pukul 07.01.
void _seed() {
  final now = DateTime.now();
  _records.putIfAbsent(_key('e6', now, 'clock_in'), () => {
    'time': DateTime(now.year, now.month, now.day, 7, 1).toIso8601String(),
    'by_name': 'Budi S.',
    'recorded_by': '103',
  });
}

Map<String, dynamic> _withStatus(Map<String, String> s) {
  final now = DateTime.now();
  final clockIn = _records[_key(s['id']!, now, 'clock_in')];
  final clockOut = _records[_key(s['id']!, now, 'clock_out')];
  return {
    ...s,
    'clock_in': clockIn == null ? null : {'time': clockIn['time'], 'by_name': clockIn['by_name']},
    'clock_out': clockOut == null ? null : {'time': clockOut['time'], 'by_name': clockOut['by_name']},
  };
}

/// GET /mobile/subordinates?filter=not_clocked_in|not_clocked_out|all&search=&page=
MockResponse _subordinates(MockRequest r) {
  final user = r.user;
  if (!user.canClockForSubordinates) {
    return MockResponse.error(403, 'Anda tidak memiliki bawahan Casual.');
  }
  _seed();

  final all = _people.map(_withStatus).toList();
  bool notIn(Map s) => s['clock_in'] == null;
  bool notOut(Map s) => s['clock_in'] != null && s['clock_out'] == null;

  final filter = '${r.query['filter'] ?? 'all'}';
  final search = '${r.query['search'] ?? ''}'.toLowerCase();
  var list = switch (filter) {
    'not_clocked_in' => all.where(notIn).toList(),
    'not_clocked_out' => all.where(notOut).toList(),
    _ => all,
  };
  if (search.isNotEmpty) {
    list = list
        .where((s) => '${s['name']}'.toLowerCase().contains(search) || '${s['nik']}'.contains(search))
        .toList();
  }

  // Paginasi 20 per halaman (PROXY-02).
  const perPage = 20;
  final page = int.tryParse('${r.query['page']}') ?? 1;
  final lastPage = list.isEmpty ? 1 : (list.length / perPage).ceil();
  final items = list.skip((page - 1) * perPage).take(perPage).toList();

  return MockResponse.ok(items, meta: {
    'current_page': page,
    'last_page': lastPage,
    'total': list.length,
    'counts': {
      'not_clocked_in': all.where(notIn).length,
      'not_clocked_out': all.where(notOut).length,
      'all': all.length,
    },
  });
}

/// POST /mobile/subordinate-attendance-events
/// Body: { events: [ {id, employee_id, event_type, device_time, latitude,
///         longitude, accuracy_m, device_id, is_offline, integrity} ] }
/// Jawaban per absen: {id, employee_id, status, code, message}.
MockResponse _postEvents(MockRequest r) {
  final user = r.user;
  _seed();
  final events = (r.body['events'] as List? ?? []).cast<Map>();
  final results = <Map<String, dynamic>>[];

  for (final e in events) {
    final id = '${e['id']}';
    final employeeId = '${e['employee_id']}';
    final type = '${e['event_type']}';

    if (_receivedById.containsKey(id)) {
      results.add(_receivedById[id]!);
      continue;
    }

    Map<String, dynamic> answer(String status, {String? code, String? message}) => {
      'id': id,
      'employee_id': employeeId,
      'status': status,
      if (code != null) 'code': code,
      if (message != null) 'message': message,
    };

    final isOffline = e['is_offline'] == true;
    final deviceTime = DateTime.parse('${e['device_time']}').toLocal();
    final occurredAt = isOffline ? deviceTime : DateTime.now();

    // Simulasi: Dedi Kurnia sudah lebih dulu diabsenkan atasan lain (Wawan)
    // dari HP lain — contoh penolakan anti-ganda (PROXY-09).
    if (employeeId == 'e3' && type == 'clock_in') {
      _records.putIfAbsent(_key('e3', occurredAt, 'clock_in'), () => {
        'time': DateTime(occurredAt.year, occurredAt.month, occurredAt.day, 7, 40).toIso8601String(),
        'by_name': 'Wawan',
        'recorded_by': '999',
      });
    }

    final now = DateTime.now();
    if (occurredAt.isBefore(DateTime(now.year, now.month, 1))) {
      results.add(answer('rejected', code: 'period_locked', message: 'Ditolak: periode dikunci'));
      continue;
    }

    final key = _key(employeeId, occurredAt, type);
    final existing = _records[key];
    if (existing != null) {
      results.add(answer('rejected',
          code: 'already_recorded',
          message: 'Sudah diabsenkan oleh ${existing['by_name']} '
              'pukul ${Fmt.time(DateTime.parse(existing['time']))}'));
      continue;
    }

    // Jendela absen shift (PROXY-13) sengaja tidak diperiksa di mockup agar
    // mudah dicoba kapan saja.
    final name = user.name.split(' ');
    _records[key] = {
      'time': occurredAt.toIso8601String(),
      'by_name': name.length > 1 ? '${name[0]} ${name[1][0]}.' : user.name,
      'recorded_by': user.id,
      'event_id': id,
      'event_type': type,
      'is_offline': isOffline,
    };
    final result = answer('accepted');
    _receivedById[id] = result;
    results.add(result);
  }
  return MockResponse.ok(results);
}

/// GET /mobile/subordinate-attendance-events?date=2026-11-03
/// Absen bawahan yang dicatat oleh pengguna ini.
MockResponse _recorded(MockRequest r) {
  final user = r.user;
  final date = '${r.query['date'] ?? Fmt.apiDate(DateTime.now())}';
  final items = <Map<String, dynamic>>[];
  _records.forEach((key, rec) {
    final parts = key.split('|');
    if (parts[1] != date || rec['recorded_by'] != user.id) return;
    final employee = _people.firstWhere((s) => s['id'] == parts[0]);
    items.add({
      'id': rec['event_id'] ?? key,
      'employee_id': parts[0],
      'employee_name': employee['name'],
      'event_type': parts[2],
      'time': rec['time'],
      'is_offline': rec['is_offline'] == true,
    });
  });
  return MockResponse.ok(items);
}
