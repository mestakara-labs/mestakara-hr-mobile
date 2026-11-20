import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/organization/data/organization_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/organization/domain/organization_entities.dart';
import 'package:mestakara_hr_mobile/features/organization/domain/organization_repository.dart';
import 'package:mestakara_hr_mobile/features/organization/presentation/screens/assignment_history_screen.dart';
import 'package:mestakara_hr_mobile/features/organization/presentation/screens/work_group_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements OrganizationRepository {}

const _group = WorkGroup(
  name: 'Kelompok Petik 3',
  subUnitName: 'Afdeling Kertamanah',
  workPattern: 'Shift Pagi',
  employmentStatus: 'Karyawan Tetap',
  locations: [(name: 'Blok A', radiusM: 50), (name: 'Blok B', radiusM: 80)],
  weekPattern: ['P', 'P', 'P', 'P', 'P', 'L', 'L'],
  supervisorName: 'Budi Santoso',
  supervisorPosition: 'Mandor',
  supervisorPhone: null,
  members: [
    GroupMember(
      name: 'Siti Rahmawati',
      positionName: 'Pemetik Teh',
      todayCode: 'P',
      isMe: true,
    ),
    GroupMember(
      name: 'Asep Hidayat',
      positionName: 'Pemetik Teh',
      todayCode: 'I',
      isMe: false,
    ),
  ],
);

final _history = AssignmentHistory(
  serviceLength: '2 th 10 bln',
  employmentStatus: 'Karyawan Tetap',
  items: [
    Assignment(
      positionName: 'Mandor Petik',
      unitName: 'Kebun Kertamanah',
      startDate: DateTime(2025, 1, 1),
      endDate: null,
      duration: '1 th 10 bln',
      status: 'Definitif',
      decreeNumber: 'SK-001',
      decreeDate: null,
    ),
  ],
);

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [organizationRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('kelompok kerja: kartu kelompok, atasan, dan anggota', (
    tester,
  ) async {
    when(() => repo.workGroup()).thenAnswer((_) async => const Ok(_group));

    await pump(tester, const WorkGroupScreen());

    expect(find.text('Kelompok Petik 3'), findsOneWidget);
    expect(
      find.text(
        'Afdeling Kertamanah · Lokasi absen: Blok A (50 m), Blok B (80 m)',
      ),
      findsOneWidget,
    );
    expect(find.text('2 orang'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Siti Rahmawati (Anda)'), findsOneWidget);
    expect(find.text('Asep Hidayat'), findsOneWidget);
  });

  testWidgets('bukan anggota regu (server kirim null) -> pesan kosong', (
    tester,
  ) async {
    when(() => repo.workGroup()).thenAnswer((_) async => const Ok(null));

    await pump(tester, const WorkGroupScreen());

    expect(
      find.text('Anda belum terdaftar di kelompok kerja (regu).'),
      findsOneWidget,
    );
  });

  testWidgets('kelompok kerja gagal dimuat -> pesan Failure tampil', (
    tester,
  ) async {
    when(() => repo.workGroup())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester, const WorkGroupScreen());

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });

  testWidgets('riwayat jabatan: ringkasan dan periode jabatan', (tester) async {
    when(() => repo.assignmentHistory()).thenAnswer((_) async => Ok(_history));

    await pump(tester, const AssignmentHistoryScreen());

    expect(find.text('2 th 10 bln'), findsOneWidget);
    expect(find.text('1 jabatan'), findsOneWidget);
    expect(find.text('Mandor Petik'), findsOneWidget);
    expect(find.text('1 Jan 2025 – sekarang · 1 th 10 bln'), findsOneWidget);
    expect(find.text('SK No. SK-001'), findsOneWidget);
  });
}
