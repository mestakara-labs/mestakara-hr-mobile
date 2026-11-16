import 'mock_server.dart';

/// Endpoint mockup: kelompok kerja & riwayat jabatan (tahap 2, PRD 4.16).
final organizationRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/work-group', _workGroup),
  MockRoute('GET', '/mobile/assignment-history', _assignmentHistory),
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
