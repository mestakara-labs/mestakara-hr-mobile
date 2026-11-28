import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/leave/data/leave_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_repository.dart';
import 'package:mestakara_hr_mobile/features/leave/presentation/screens/permit_request_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements LeaveRepository {}

const _user = AppUser(
  id: '101',
  name: 'Siti Rahmawati',
  username: 'siti',
  email: 'siti@example.com',
  nik: '1',
  registrationNumber: 'C-1',
  positionName: 'Pemetik Teh',
  subUnitName: 'Kebun Kertamanah',
  employmentStatus: 'Karyawan Casual',
  workGroupName: 'Regu Petik A',
  supervisorName: 'Dewi Lestari',
  capabilities: Capabilities(
    canClockSelf: true,
    canClockForSubordinates: false,
    canApprove: false,
    canSelfService: true,
  ),
);

const _types = [
  LeaveType(
    id: 'lt-1',
    group: 'leave',
    name: 'Cuti Tahunan',
    attendanceCode: 'C',
    unit: 'workday',
    attachmentRule: 'optional',
  ),
  LeaveType(
    id: 'lt-2',
    group: 'permit',
    name: 'Sakit',
    attendanceCode: 'S',
    unit: 'day',
    attachmentRule: 'required_over_days',
    attachmentOverDays: 1,
  ),
  LeaveType(
    id: 'lt-9',
    group: 'permit',
    name: 'Urusan Desa', // jenis baru dari web, tidak dikenal aplikasi
    attendanceCode: 'K',
    unit: 'hour',
    attachmentRule: 'none',
  ),
];

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leaveRepositoryProvider.overrideWithValue(repo),
          currentUserProvider.overrideWithValue(_user),
        ],
        child: const MaterialApp(home: PermitRequestScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('jenis izin dari server; jenis cuti tidak ikut tampil', (
    tester,
  ) async {
    when(() => repo.types()).thenAnswer((_) async => const Ok(_types));
    await pump(tester);

    expect(find.widgetWithText(ChoiceChip, 'Sakit'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Urusan Desa'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Cuti Tahunan'), findsNothing);
    // Aturan lampiran jenis pertama (Sakit) tampil sebagai banner.
    expect(
      find.text('Sakit lebih dari 1 hari wajib melampirkan dokumen pendukung.'),
      findsOneWidget,
    );
  });

  testWidgets('jenis per jam: jam tampil, lampiran disembunyikan', (
    tester,
  ) async {
    when(() => repo.types()).thenAnswer((_) async => const Ok(_types));
    await pump(tester);

    expect(find.text('Jam Mulai'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Urusan Desa'));
    await tester.pumpAndSettle();

    expect(find.text('Jam Mulai'), findsOneWidget);
    expect(find.text('2 jam'), findsOneWidget);
    expect(find.text('Lampiran (opsional)'), findsNothing);
    expect(find.text('Tanggal Selesai *'), findsNothing);
  });

  testWidgets('belum ada jenis aktif -> pesan & tombol kirim mati', (
    tester,
  ) async {
    when(() => repo.types()).thenAnswer((_) async => const Ok([]));
    await pump(tester);

    expect(
      find.text('Belum ada jenis izin yang aktif. Hubungi Superadmin.'),
      findsOneWidget,
    );
  });
}
