import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/connectivity.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/core/platform/device_integrity.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_local_data_source.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/sync_queue.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/attendance_providers.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/clock_controller.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/screens/blocked_screen.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/screens/clock_result_screen.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/screens/clock_screen.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';
import 'package:mocktail/mocktail.dart';

import '../fake_queue_db.dart';
import '../fixtures.dart';

class _MockIntegrity extends Mock implements DeviceIntegrity {}

class _MockRepo extends Mock implements AttendanceRepository {}

class _MockSync extends Mock implements SyncQueue {}

const _user = AppUser(
  id: 'u1',
  name: 'Siti Aminah',
  username: 'siti',
  email: 'siti@example.com',
  nik: '1',
  registrationNumber: '1',
  positionName: 'Pemetik',
  subUnitName: 'Afdeling A',
  employmentStatus: 'Karyawan Tetap',
  workGroupName: 'Regu A',
  supervisorName: 'Budi',
  capabilities: Capabilities(
    canClockSelf: true,
    canClockForSubordinates: false,
    canApprove: false,
    canSelfService: false,
  ),
);

void main() {
  late FakeQueueDb db;
  late _MockSync sync;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  Future<void> pump(WidgetTester tester, {IntegrityResult deviceCheck = IntegrityResult.safe}) async {
    db = FakeQueueDb();
    sync = _MockSync();
    final integrity = _MockIntegrity();
    final repo = _MockRepo();
    when(() => integrity.check()).thenAnswer((_) async => deviceCheck);
    when(() => repo.todayShift()).thenAnswer((_) async => const Ok(shiftPagi));

    final router = GoRouter(
      initialLocation: '/clock',
      routes: [
        GoRoute(path: '/clock', builder: (_, _) => const ClockScreen(type: ClockEventType.clockIn)),
        GoRoute(
          path: '/clock-result',
          builder: (_, s) => ClockResultScreen(outcome: s.extra as ClockOutcome),
        ),
        GoRoute(
          path: '/clock-blocked',
          builder: (_, s) => BlockedScreen(integrity: s.extra as IntegrityResult),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          currentUserProvider.overrideWithValue(_user),
          isOnlineProvider.overrideWith((ref) => Stream.value(false)),
          deviceIntegrityProvider.overrideWithValue(integrity),
          skipIntegrityCheckProvider.overrideWithValue(false),
          gpsBestFixProvider.overrideWithValue(({onProgress}) async => fixA),
          workLocationsProvider.overrideWith((ref) async => <WorkLocation>[blokA]),
          attendanceRepositoryProvider.overrideWithValue(repo),
          attendanceQueueRepositoryProvider.overrideWithValue(
            AttendanceQueueRepositoryImpl(
              AttendanceQueueLocalDataSource(openDb: () async => db),
              deviceId: () async => 'DEV-1',
            ),
          ),
          syncQueueProvider.overrideWithValue(sync),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // Beberapa frame: periksa HP, ambil GPS, cek area.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('HP di-root → pindah ke layar "Absen Diblokir"', (tester) async {
    await pump(
      tester,
      deviceCheck: const IntegrityResult(rooted: true, emulator: false, mockedLocation: false, developerMode: false),
    );

    expect(find.text('Absen Diblokir'), findsOneWidget);
    expect(find.text('HP di-root'), findsWidgets);
    expect(db.rows, isEmpty);
  });

  testWidgets('offline: absen masuk tersimpan di antrean dengan jam HP → "Tersimpan – Menunggu Sinyal"', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Kebun Blok A'), findsOneWidget);
    expect(find.text('Di dalam area'), findsOneWidget);
    expect(find.text('Offline · pakai jam HP'), findsOneWidget);

    // Tombol ada di bawah lembar (ListView), gulir sampai terlihat.
    final button = find.text('Absen Masuk Sekarang');
    await tester.dragUntilVisible(button, find.byType(ListView), const Offset(0, -300));
    expect(button, findsOneWidget);
    await tester.tap(button);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Disimpan di antrean HP, ditandai offline, tidak dicoba kirim.
    expect(db.rows, hasLength(1));
    expect(db.rows.single['kind'], 'self');
    expect(db.rows.single['status'], 'pending');
    expect(db.rows.single['payload'], contains('"is_offline":true'));
    verifyNever(() => sync());

    expect(find.text('Absen Masuk Tersimpan'), findsOneWidget);
    expect(find.text('Menunggu sinyal'), findsOneWidget);
    expect(find.text('Jam HP (offline)'), findsOneWidget);
  });
}
