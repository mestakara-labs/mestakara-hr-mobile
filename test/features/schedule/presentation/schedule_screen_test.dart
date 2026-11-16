import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/reminder_scheduler.dart';
import 'package:mestakara_hr_mobile/features/schedule/data/schedule_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_entities.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_repository.dart';
import 'package:mestakara_hr_mobile/features/schedule/presentation/screens/schedule_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ScheduleRepository {}

class _MockScheduler extends Mock implements ReminderScheduler {}

/// Jadwal di sekitar hari ini, karena layar membuka bulan berjalan dan
/// memilih tanggal hari ini.
ScheduleRange _range() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return ScheduleRange(
    workGroupName: 'Regu Petik A',
    locationNames: const ['Blok A', 'Blok B'],
    days: [
      ScheduleDay(
        date: today,
        shiftCode: 'P',
        shiftName: 'Pagi',
        isOff: false,
        startTime: '08:00',
        endTime: '16:00',
        checkinOpen: '07:30',
        checkinClose: '08:10',
        checkoutOpen: '16:00',
        checkoutClose: '20:00',
        lateToleranceMinutes: 10,
      ),
    ],
    holidays: [
      Holiday(
        date: today.add(const Duration(days: 40)),
        name: 'Hari Raya',
        type: 'Libur Nasional',
      ),
    ],
  );
}

void main() {
  late _MockRepo repo;
  late _MockScheduler scheduler;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(<ScheduleDay>[]);
  });

  setUp(() {
    repo = _MockRepo();
    scheduler = _MockScheduler();
    when(() => scheduler.scheduleShiftReminders(any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(repo),
          reminderSchedulerProvider.overrideWithValue(scheduler),
        ],
        // ScheduleScreen adalah isi tab (tanpa Scaffold sendiri).
        child: const MaterialApp(home: Scaffold(body: ScheduleScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan kelompok kerja, rincian hari ini, dan hari libur', (
    tester,
  ) async {
    final range = _range();
    when(() => repo.range(any(), any())).thenAnswer((_) async => Ok(range));

    await pump(tester);

    // Pengingat absen dijadwalkan ulang dari jadwal yang baru dimuat.
    verify(() => scheduler.scheduleShiftReminders(range.days)).called(1);

    expect(find.text('Regu Petik A'), findsOneWidget);
    expect(find.text('Lokasi absen: Blok A, Blok B'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Shift Pagi · 08.00–16.00'), findsOneWidget);
    expect(find.text('Toleransi terlambat 10 mnt'), findsOneWidget);
    expect(find.text('07.30–08.10'), findsOneWidget);
    expect(find.text('16.00–20.00'), findsOneWidget);

    // Scrollable pertama = daftar halaman (yang lain = grid kalender).
    await tester.scrollUntilVisible(
      find.text('Hari Raya'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hari Raya'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.range(any(), any())).thenAnswer(
      (_) async => const Err(NetworkFailure()),
    );

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    verifyNever(() => scheduler.scheduleShiftReminders(any()));
  });
}
