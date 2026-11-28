import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/connectivity.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_queue_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/sync_queue.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/attendance_providers.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/screens/pending_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockQueue extends Mock implements AttendanceQueueRepository {}

class _MockSync extends Mock implements SyncQueue {}

void main() {
  late _MockQueue queue;
  late _MockSync sync;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    queue = _MockQueue();
    sync = _MockSync();
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok('u1'));
  });

  Future<void> pump(WidgetTester tester, List<QueuedEvent> items, {bool online = true}) async {
    when(() => queue.all('u1')).thenAnswer((_) async => Ok(items));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceQueueRepositoryProvider.overrideWithValue(queue),
          syncQueueProvider.overrideWithValue(sync),
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        ],
        child: const MaterialApp(home: PendingScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan isi antrean, jumlah per status, dan alasan penolakan', (tester) async {
    await pump(tester, [
      queued('A', isOffline: true),
      queued('B', kind: queueKindProxy, eventType: 'clock_out', status: QueueStatus.sending),
      queued('C', status: QueueStatus.rejected, rejectReason: 'Ditolak: periode dikunci'),
    ]);

    expect(find.text('2 absen belum terkirim'), findsOneWidget);
    expect(find.text('Ditolak: Ditolak: periode dikunci'), findsOneWidget);
    expect(find.text('Hubungi Superadmin untuk koreksi'), findsOneWidget);
    expect(find.text('Offline · jam HP 07.45'), findsOneWidget);
    expect(find.text('Menunggu'), findsNWidgets(2)); // tile statistik + pil
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('antrean kosong → tombol Kirim Sekarang nonaktif', (tester) async {
    await pump(tester, []);

    expect(find.text('Semua absen sudah terkirim'), findsOneWidget);
    expect(find.text('Tidak ada absen di antrean.'), findsOneWidget);
    await tester.tap(find.text('Kirim Sekarang'));
    verifyNever(() => sync());
  });

  testWidgets('Kirim Sekarang → kirim antrean & tampilkan jumlah terkirim', (tester) async {
    when(() => sync()).thenAnswer(
      (_) async => {
        'A': const SyncResult(id: 'A', accepted: true),
        'B': const SyncResult(id: 'B', accepted: false, message: 'Ditolak'),
      },
    );
    await pump(tester, [queued('A'), queued('B')]);

    await tester.tap(find.text('Kirim Sekarang'));
    await tester.pumpAndSettle();

    verify(() => sync()).called(1);
    expect(find.text('1 absen terkirim.'), findsOneWidget);
  });

  testWidgets('tidak ada sinyal saat kirim → pesan periksa sinyal', (tester) async {
    when(() => sync()).thenAnswer((_) async => {});
    await pump(tester, [queued('A')], online: false);

    await tester.tap(find.text('Kirim Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Belum terkirim. Periksa sinyal lalu coba lagi.'), findsOneWidget);
  });
}
