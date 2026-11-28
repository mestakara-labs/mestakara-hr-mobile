import 'mock_overtime.dart';
import 'mock_server.dart';

/// Endpoint mockup: kelompok kerja & riwayat jabatan (tahap 2, PRD 4.16).
final organizationRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/work-group', _workGroup),
  MockRoute('GET', '/mobile/assignment-history', _assignmentHistory),
  MockRoute('GET', '/mobile/organization', _organization),
];

/// GET /mobile/work-group
MockResponse _workGroup(MockRequest r) {
  final user = r.user;
  final members = [
    {'id': '101', 'name': 'Siti Rahmawati', 'position_name': 'Pemetik Teh', 'today_code': 'P'},
    {'id': '201', 'name': 'Rina Marlina', 'position_name': 'Pemetik Teh', 'today_code': 'P'},
    {'id': '202', 'name': 'Andi Saputra', 'position_name': 'Pemetik Teh', 'today_code': 'P'},
    {'id': '203', 'name': 'Sari Wulandari', 'position_name': 'Pemetik Teh', 'today_code': 'P'},
    {'id': '204', 'name': 'Dedi Kurnia', 'position_name': 'Perawat Kebun', 'today_code': 'I'},
    {'id': '205', 'name': 'Yusuf Hidayat', 'position_name': 'Perawat Kebun', 'today_code': 'P'},
  ];
  return MockResponse.ok({
    'name': 'Regu Petik A',
    'sub_unit_name': 'Kebun Kertamanah',
    'work_pattern': 'Shift Pagi',
    'employment_status': 'Casual',
    'locations': [
      {'name': 'Blok A', 'radius_m': 50},
      {'name': 'Blok B', 'radius_m': 80},
    ],
    // Pola mingguan Senin → Minggu.
    'week_pattern': ['P', 'P', 'P', 'P', 'P', 'L', 'L'],
    'supervisor': {
      'name': 'Dewi Lestari',
      'position_name': 'Mandor Regu Petik',
      'phone': '081234567890',
    },
    'members': [
      for (final m in members) {...m, 'is_me': m['id'] == user.id},
    ],
  });
}

/// GET /mobile/assignment-history
MockResponse _assignmentHistory(MockRequest r) {
  r.user;
  return MockResponse.ok({
    'service_length': '2 th 10 bln',
    'employment_status': 'Casual',
    'items': [
      {
        'position_name': 'Pemetik Teh',
        'unit_name': 'Regu Petik A · Kebun Kertamanah',
        'start_date': '2025-01-01',
        'end_date': null,
        'duration': '1 th 10 bln',
        'assignment_status': 'Definitif',
        'decree_number': 'R2/SDM/012/2025',
        'decree_date': '2024-12-20',
      },
      {
        'position_name': 'Pemetik Teh',
        'unit_name': 'Regu Petik B · Kebun Kertamanah',
        'start_date': '2024-03-01',
        'end_date': '2024-12-31',
        'duration': '10 bln',
        'assignment_status': 'Plt',
        'decree_number': 'R2/SDM/088/2024',
        'decree_date': '2024-06-24',
      },
      {
        'position_name': 'Pemandu Wisata',
        'unit_name': 'Regu Wisata · Agrowisata Ciater',
        'start_date': '2024-01-01',
        'end_date': '2024-02-29',
        'duration': '2 bln',
        'assignment_status': 'Definitif',
        'decree_number': 'R2/SDM/031/2019',
        'decree_date': '2019-02-25',
      },
    ],
  });
}

/// GET /mobile/organization — atasan berjenjang sampai puncak sub unit,
/// saya, dan bawahan langsung (data dari mockPeople di mock_overtime.dart).
MockResponse _organization(MockRequest r) {
  final me = r.user;
  Map<String, dynamic> person(String id, {bool direct = false, bool isMe = false}) {
    final p = mockPeople[id]!;
    return {
      'employee_id': id,
      'name': p['name'],
      'initials': mockInitials(p['name']),
      'position_title': p['position_title'],
      'brm_level': p['brm_level'],
      'employment_status': p['employment_status'],
      'badge': isMe ? 'BRM-${p['brm_level']}' : p['employment_status'],
      'is_direct_supervisor': direct,
    };
  }

  if (!mockPeople.containsKey(me.id)) {
    return MockResponse.ok({
      'title': me.subUnitName,
      'work_group_name': null,
      'sub_unit_name': me.subUnitName,
      'supervisors': [],
      'me': {
        'employee_id': me.id,
        'name': me.name,
        'initials': mockInitials(me.name),
        'position_title': me.positionName,
        'brm_level': null,
        'employment_status': me.employmentStatus,
        'badge': null,
        'is_direct_supervisor': false,
      },
      'subordinates': [],
      'direct_subordinate_count': 0,
      'source_note': 'Data dari Master Organisasi',
    });
  }

  final chain = <String>[];
  var current = mockPeople[me.id]!['supervisor'] as String?;
  while (current != null && !chain.contains(current)) {
    chain.add(current);
    current = mockPeople[current]!['supervisor'] as String?;
  }
  final subs = mockDirectSubordinates(me.id)
    ..sort((a, b) => (mockPeople[a]!['name'] as String).compareTo(mockPeople[b]!['name'] as String));
  final group = mockPeople[me.id]!['work_group_name'] as String;
  return MockResponse.ok({
    'title': [if (group != '-') group, me.subUnitName].join(' · '),
    'work_group_name': group == '-' ? null : group,
    'sub_unit_name': me.subUnitName,
    'supervisors': [
      for (final id in chain.reversed) person(id, direct: id == chain.first),
    ],
    'me': person(me.id, isMe: true),
    'subordinates': [for (final id in subs) person(id)],
    'direct_subordinate_count': subs.length,
    'source_note': 'Data dari Master Organisasi',
  });
}
