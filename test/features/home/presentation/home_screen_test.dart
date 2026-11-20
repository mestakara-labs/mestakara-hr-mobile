import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/connectivity.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/home/data/home_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/home/domain/home_entities.dart';
import 'package:mestakara_hr_mobile/features/home/domain/home_repository.dart';
import 'package:mestakara_hr_mobile/features/home/presentation/home_providers.dart';
import 'package:mestakara_hr_mobile/features/home/presentation/screens/home_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../attendance/fixtures.dart';

class _MockRepo extends Mock implements HomeRepository {}

AppUser _user(Capabilities caps) => AppUser(
  id: 'u1',
  name: 'Siti Aminah',
  username: 'siti',
  email: 'siti@example.com',
  nik: '3201',
  registrationNumber: '1',
  positionName: 'Pemetik',
  subUnitName: 'Afdeling A',
  employmentStatus: 'Karyawan Casual',
  workGroupName: 'Regu A',
  supervisorName: 'Budi',
  capabilities: caps,
);

const _casual = Capabilities(
  canClockSelf: true,
  canClockForSubordinates: false,
  canApprove: false,
  canSelfService: false,
);

const _supervisor = Capabilities(
  canClockSelf: false,
  canClockForSubordinates: true,
  canApprove: true,
  canSelfService: true,
);

final _today = TodayInfo(
  shift: const TodayShift(
    name: 'Pagi',
    startTime: '08:00',
    endTime: '16:00',
    checkinOpen: '07:30',
    checkinClose: '08:10',
    checkoutOpen: '16:00',
    checkoutClose: '20:00',
  ),
  clockIn: TodayClock(time: DateTime(2026, 11, 16, 7, 52), label: 'Tepat waktu'),
  clockOut: null,
  presentDays: 12,
  lateMinutes: 5,
  outsideArea: 1,
  recentEvents: [
    RecentEvent(
      isClockIn: true,
      time: DateTime(2026, 11, 16, 7, 52),
      locationName: 'Kebun Blok A',
      label: 'Tepat waktu',
    ),
  ],
  fromCache: false,
);

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repo = _MockRepo();
    when(() => repo.today()).thenAnswer((_) async => Ok(_today));
    when(() => repo.week(any(), any())).thenAnswer(
      (_) async => Ok([
        // Nama shift panjang dari server tidak lagi berdesakan: chip memakai
        // kode singkat, jam ditulis di bawahnya.
        WeekDay(
          date: DateTime(2026, 11, 16),
          shiftName: 'Demo Mobile Pagi Panjang Sekali',
          shiftCode: 'DM',
          startTime: '07:00',
          endTime: '17:00',
          isOff: false,
        ),
        WeekDay(date: DateTime(2026, 11, 21), shiftName: 'Tanpa jadwal', isOff: true),
        WeekDay(date: DateTime(2026, 11, 22), shiftName: 'Libur', isOff: true),
      ]),
    );
    when(() => repo.subordinateCounts()).thenAnswer(
      (_) async => const Ok(SubordinateCounts(total: 10, notClockedIn: 3)),
    );
  });

  Future<void> pump(
    WidgetTester tester,
    Capabilities caps, {
    List<QueuedEvent> queue = const [],
  }) async {
    // Layar tinggi agar seluruh isi ListView ikut dibangun.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(_user(caps)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          queueProvider.overrideWith((ref) async => queue),
          homeRepositoryProvider.overrideWithValue(repo),
          shiftRemindersProvider.overrideWith((ref) async {}),
        ],
        child: const MaterialApp(home: Scaffold(body: HomeScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('karyawan Casual: kartu jam, menu absen sendiri, jadwal & aktivitas', (tester) async {
    await pump(tester, _casual);

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('NIK 3201'), findsOneWidget);
    expect(find.text('● Online'), findsOneWidget);
    expect(find.text('Pagi · 08.00–16.00'), findsOneWidget);
    expect(find.text('Absen Pulang'), findsOneWidget);
    expect(find.text('Rekap Kehadiran'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    for (final label in ['Riwayat Absensi', 'Jadwal Shift', 'Absen Tertunda', 'Profil & Akun']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final label in ['Absenkan Bawahan', 'Absen Dicatat', 'Izin & Cuti', 'Persetujuan']) {
      expect(find.text(label), findsNothing, reason: label);
    }

    expect(find.text('Jadwal Minggu Ini'), findsOneWidget);
    expect(find.text('DM'), findsOneWidget);
    expect(find.text('07.00–17.00'), findsOneWidget);
    expect(find.text('Libur'), findsNWidgets(2)); // chip 21 & 22 Nov
    expect(find.text('Tanpa jadwal'), findsOneWidget);
    expect(find.text('Tidak ada shift'), findsOneWidget);
    expect(find.text('Aktivitas Terakhir'), findsOneWidget);
    expect(find.text('Absen Masuk'), findsOneWidget); // aktivitas terakhir
    expect(find.textContaining('belum terkirim'), findsNothing);
    verifyNever(() => repo.subordinateCounts());
  });

  testWidgets('atasan: kartu bawahan & menu absenkan bawahan, tanpa jadwal', (tester) async {
    await pump(tester, _supervisor);

    expect(find.text('10 bawahan Casual · posisi GPS Anda dipakai'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    // Tombol di kartu + pintasan di menu Layanan.
    expect(find.text('Absenkan Bawahan'), findsNWidgets(2));

    for (final label in [
      'Absen Dicatat',
      'Absen Tertunda',
      'Izin & Cuti',
      'Lembur',
      'Slip Upah',
      'Persetujuan',
      'Profil & Akun',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final label in ['Riwayat Absensi', 'Jadwal Shift', 'Jadwal Minggu Ini', 'Rekap Kehadiran']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.text('Absen Bawahan yang Anda Catat'), findsOneWidget);
    verifyNever(() => repo.today());
  });

  testWidgets('tanpa fitur absen: hanya pesan penjelasan', (tester) async {
    await pump(
      tester,
      const Capabilities(
        canClockSelf: false,
        canClockForSubordinates: false,
        canApprove: false,
        canSelfService: true,
      ),
    );

    expect(find.text('Tidak ada fitur absen untuk akun ini'), findsOneWidget);
    expect(find.text('Layanan'), findsNothing);
  });

  testWidgets('banner tertunda: hitung yang belum terkirim, abaikan yang ditolak', (tester) async {
    await pump(
      tester,
      _casual,
      queue: [
        queued('A'),
        queued('B', status: QueueStatus.rejected),
      ],
    );

    expect(find.text('1 absen belum terkirim'), findsOneWidget);
    expect(
      find.text('Absen Masuk · Sen, 16 Nov 07.45 tersimpan di HP. Dikirim otomatis saat ada sinyal.'),
      findsOneWidget,
    );
  });

  testWidgets('banner tertunda: lebih dari satu absen', (tester) async {
    await pump(tester, _supervisor, queue: [queued('A'), queued('B', kind: queueKindProxy)]);

    expect(find.text('2 absen belum terkirim'), findsOneWidget);
    expect(find.text('Tersimpan aman di HP dan dikirim otomatis saat ada sinyal.'), findsOneWidget);
  });
}
