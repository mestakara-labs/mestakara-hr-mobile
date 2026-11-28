import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_entities.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_repository.dart';
import 'package:mestakara_hr_mobile/features/overtime/presentation/screens/overtime_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements OvertimeRepository {}

AppUser _user({bool mandor = false}) => AppUser(
  id: '1',
  name: mandor ? 'Dewi Lestari' : 'Siti Rahmawati',
  username: 'u',
  email: 'u@example.com',
  nik: '1',
  registrationNumber: 'C-1',
  positionName: mandor ? 'Mandor Regu Petik' : 'Pemetik Teh',
  subUnitName: 'Kebun Kertamanah',
  employmentStatus: 'Karyawan Casual',
  workGroupName: 'Regu Petik A',
  supervisorName: 'Budi Santoso',
  capabilities: Capabilities(
    canClockSelf: true,
    canClockForSubordinates: mandor,
    canApprove: mandor,
    canSelfService: true,
    canSubmitOvertime: mandor,
  ),
);

OvertimeBatch _batch({
  String status = 'pending',
  bool isMine = true,
  String forLabel = 'Saya + 3 anggota',
  String? submitter,
  int count = 4,
}) => OvertimeBatch(
  batchId: 'b1',
  date: DateTime(2026, 11, 14),
  startTime: '16:00',
  endTime: '19:00',
  hours: 3,
  description: 'Pengawasan petik blok 12',
  type: 'Reguler',
  source: 'mobile',
  status: status,
  stage: status == 'pending' ? 'pending_supervisor' : null,
  isMine: isMine,
  includesSelf: true,
  employeeCount: count,
  forLabel: forLabel,
  submittedBy: submitter == null
      ? null
      : OvertimePerson(employeeId: 'x', name: submitter, positionTitle: 'Mandor Regu Petik B'),
  employees: const [],
);

OvertimeMonth _month(List<OvertimeBatch> items) => OvertimeMonth(
  totalHours: 6,
  count: 3,
  approvedHours: 3,
  pendingHours: 3,
  weekHours: 0,
  typeLabel: 'Lembur reguler',
  maxHoursPerDay: 4,
  maxHoursPerWeek: 18,
  estimatedPay: 270200,
  rulesNote: 'Kelipatan 30 menit · keterangan wajib diisi',
  items: items,
);

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
    registerFallbackValue(DateTime(2026));
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester, AppUser user) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          overtimeRepositoryProvider.overrideWithValue(repo),
          currentUserProvider.overrideWithValue(user),
        ],
        child: const MaterialApp(home: OvertimeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Mandor: rekap, riwayat kiriman, tab, tombol Ajukan Lembur', (
    tester,
  ) async {
    when(() => repo.month(any())).thenAnswer(
      (_) async => Ok(_month([_batch(), _batch(status: 'partial', forLabel: 'Saya')])),
    );

    await pump(tester, _user(mandor: true));

    expect(find.text('6 jam'), findsOneWidget);
    expect(find.text('3 kali · Lembur reguler'), findsOneWidget);
    expect(find.text('Pengajuan Saya'), findsOneWidget);
    expect(find.text('Usulan Bawahan'), findsOneWidget);
    expect(find.text('16.00 – 19.00'), findsNWidgets(2));
    expect(find.text('Untuk: Saya + 3 anggota'), findsOneWidget);
    expect(find.text('Menunggu atasan'), findsOneWidget);
    expect(find.text('Sebagian disetujui'), findsOneWidget);
    expect(find.text('Ajukan Lembur'), findsOneWidget);
    expect(find.text('Kelipatan 30 menit · keterangan wajib diisi'), findsOneWidget);
  });

  testWidgets('karyawan biasa: tanpa tombol ajukan & tanpa tab bawahan', (
    tester,
  ) async {
    when(() => repo.month(any())).thenAnswer(
      (_) async => Ok(
        _month([_batch(isMine: false, forLabel: 'Siti', submitter: 'Dewi Lestari', count: 1)]),
      ),
    );

    await pump(tester, _user());

    expect(find.text('Ajukan Lembur'), findsNothing);
    expect(find.text('Usulan Bawahan'), findsNothing);
    expect(find.textContaining('Lembur diajukan oleh Mandor'), findsOneWidget);
    expect(find.text('Oleh Dewi Lestari · Mandor Regu Petik B'), findsOneWidget);
  });

  testWidgets('tab Usulan Bawahan menampilkan ringkasan & kiriman bawahan', (
    tester,
  ) async {
    when(() => repo.month(any())).thenAnswer((_) async => Ok(_month([])));
    when(() => repo.subordinateProposals(any())).thenAnswer(
      (_) async => Ok(
        SubordinateProposals(
          totalHours: 22,
          proposalCount: 3,
          peopleCount: 9,
          submitterCount: 2,
          pending: 2,
          approved: 1,
          rejected: 0,
          partial: 0,
          items: [_batch(isMine: false, submitter: 'Agus Wijaya')],
        ),
      ),
    );

    await pump(tester, _user(mandor: true));
    await tester.tap(find.text('Usulan Bawahan'));
    await tester.pumpAndSettle();

    expect(find.text('22 jam'), findsOneWidget);
    expect(find.text('3 usulan · 9 orang · dari 2 pengaju'), findsOneWidget);
    expect(find.text('Oleh Agus Wijaya · Mandor Regu Petik B'), findsOneWidget);
  });

  testWidgets('bulan tanpa lembur -> pesan kosong', (tester) async {
    when(() => repo.month(any())).thenAnswer((_) async => Ok(_month([])));
    await pump(tester, _user());
    expect(find.text('Belum ada lembur di bulan ini.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.month(any()))
        .thenAnswer((_) async => const Err(NetworkFailure()));
    await pump(tester, _user());
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
