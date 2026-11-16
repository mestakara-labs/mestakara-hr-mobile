import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_queue_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/screens/history_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRepo extends Mock implements AttendanceRepository {}

class _MockQueue extends Mock implements AttendanceQueueRepository {}

const _summary = HistorySummary(
  attendanceRate: 95,
  workedDays: 19,
  activeDays: 20,
  counts: {'K': 19, 'S': 1},
  outsideArea: 1,
  offline: 2,
  bySupervisor: 0,
);

void main() {
  late _MockRepo repo;
  late _MockQueue queue;
  final now = DateTime.now();
  final day2 = DateTime(now.year, now.month, 2);

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    repo = _MockRepo();
    queue = _MockQueue();
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok('u1'));
    when(() => queue.all('u1')).thenAnswer((_) async => const Ok([]));
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceRepositoryProvider.overrideWithValue(repo),
          attendanceQueueRepositoryProvider.overrideWithValue(queue),
        ],
        child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan ringkasan & hari dari server', (tester) async {
    when(() => repo.history(any())).thenAnswer(
      (_) async => Ok(
        HistoryMonth(
          summary: _summary,
          days: [
            HistoryDay(
              date: day2,
              code: 'K',
              codeLabel: 'Kerja',
              flags: const ['outside_area'],
              clockIn: DateTime(day2.year, day2.month, 2, 7, 50),
            ),
          ],
        ),
      ),
    );

    await pump(tester);

    expect(find.text('Riwayat Absen'), findsOneWidget);
    expect(find.text('Detail Harian'), findsOneWidget);
    expect(find.text('Di luar area'), findsOneWidget);
    expect(find.text('✓ Terkirim'), findsOneWidget);
  });

  testWidgets('absen di antrean HP ikut tampil sebagai Menunggu (HIST-02)', (tester) async {
    when(() => repo.history(any())).thenAnswer(
      (_) async => const Ok(HistoryMonth(summary: _summary, days: [])),
    );
    when(() => queue.all('u1')).thenAnswer(
      (_) async => Ok([queued('A', deviceTime: DateTime(now.year, now.month, 1, 7, 45), isOffline: true)]),
    );

    await pump(tester);

    expect(find.text('⏳ Menunggu'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Belum ada absen pada bulan ini.'), findsNothing);
  });

  testWidgets('gagal memuat → pesan Failure tampil', (tester) async {
    when(() => repo.history(any())).thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
