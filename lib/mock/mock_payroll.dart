import '../core/formatters.dart';
import 'mock_server.dart';

/// Endpoint mockup: upah dan slip (tahap 2, PRD 4.11).
final payrollRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/payslips', _list),
  MockRoute('GET', '/mobile/payslips/{period}', _detail),
];

/// Data contoh 4 periode terakhir yang sudah dikunci (bulan lalu ke belakang).
/// Angka: (hke, hadir, upah harian×hadir, lembur, jam lembur, premi hadir,
///         premi petik, uang makan, bpjs, pph21, potongan unit).
final _samples = [
  (22, 21, 4250000, 270200, 6, 500000, 300000, 525000, 170000, 58700, 25000),
  (22, 22, 4400000, 180000, 4, 500000, 120000, 550000, 170000, 72700, 25000),
  (21, 21, 4250000, 225000, 5, 500000, 280000, 525000, 170000, 54100, 25000),
  (23, 22, 4400000, 90000, 2, 0, 410000, 550000, 170000, 0, 0),
];

const _bank = {
  'name': 'Bank Mandiri',
  'account_masked': '•••• 4821',
};

/// Periode ke-i sebelum bulan ini (i = 1 → bulan lalu).
DateTime _periodMonth(int i) {
  final now = DateTime.now();
  return DateTime(now.year, now.month - i, 1);
}

Map<String, dynamic> _build(int index, String userName) {
  final s = _samples[index];
  final month = _periodMonth(index + 1);
  final earnings = [
    {'label': 'Upah harian × ${s.$2} HK', 'amount': s.$3},
    {'label': 'Tunjangan Lembur (${s.$5} jam)', 'amount': s.$4},
    {'label': 'Premi hadir penuh', 'amount': s.$6},
    {'label': 'Premi petik (kg)', 'amount': s.$7},
    {'label': 'Uang Makan (${s.$2} hari)', 'amount': s.$8},
  ];
  final deductions = [
    {'label': 'BPJS TK/KES', 'amount': s.$9},
    {'label': 'PPh21', 'amount': s.$10},
    {'label': 'Unit', 'amount': s.$11},
  ];
  final gross = earnings.fold<int>(0, (a, e) => a + (e['amount'] as int));
  final cut = deductions.fold<int>(0, (a, e) => a + (e['amount'] as int));
  return {
    'period': Fmt.apiMonth(month),
    'period_label': Fmt.monthYear(month),
    'status': 'locked',
    'scheme': 'Harian (Casual)',
    'hke': s.$1,
    'present_days': s.$2,
    'earnings': earnings,
    'deductions': deductions,
    'gross_pay': gross,
    'total_deductions': cut,
    'net_pay': gross - cut,
    'bank': {..._bank, 'holder': userName},
    'pdf_url': null, // TODO(PAY-04): diisi backend (signed URL).
  };
}

/// GET /mobile/payslips
MockResponse _list(MockRequest r) {
  final user = r.user;
  final items = [for (var i = 0; i < _samples.length; i++) _build(i, user.name)];
  return MockResponse.ok({
    'items': items,
    'draft_note': 'Periode ${Fmt.monthYear(DateTime.now())} masih berstatus draf.',
  });
}

/// GET /mobile/payslips/{period}  (period: 2026-10)
MockResponse _detail(MockRequest r) {
  final user = r.user;
  for (var i = 0; i < _samples.length; i++) {
    final slip = _build(i, user.name);
    if (slip['period'] == r.params['period']) {
      slip['employee'] = {
        'name': user.name,
        'registration_number': user.registrationNumber,
        'position_name': user.positionName,
        'sub_unit_name': user.subUnitName,
      };
      return MockResponse.ok(slip);
    }
  }
  return MockResponse.error(404, 'Slip periode ini belum tersedia.');
}
