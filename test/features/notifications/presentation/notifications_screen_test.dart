import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/notifications/data/notifications_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/notifications_entities.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/notifications_repository.dart';
import 'package:mestakara_hr_mobile/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements NotificationsRepository {}

AppNotification _n(String id, String title, DateTime at, {bool read = false}) =>
    AppNotification(
      id: id,
      type: 'reminder_clock_in',
      title: title,
      body: 'Isi $title',
      createdAt: at,
      isRead: read,
    );

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('dikelompokkan per waktu dan bisa ditandai semua dibaca', (tester) async {
    final now = DateTime.now();
    when(() => repo.list()).thenAnswer(
      (_) async => Ok([
        _n('1', 'Pengingat masuk', now),
        _n('2', 'Absen terkirim', now.subtract(const Duration(days: 1)), read: true),
        _n('3', 'Periode dikunci', now.subtract(const Duration(days: 5))),
      ]),
    );

    when(() => repo.markAllRead()).thenAnswer((_) async => const Ok(null));

    await pump(tester);

    expect(find.text('HARI INI'), findsOneWidget);
    expect(find.text('KEMARIN'), findsOneWidget);
    expect(find.text('SEBELUMNYA'), findsOneWidget);
    expect(find.text('2 belum dibaca'), findsOneWidget);

    await tester.tap(find.text('Tandai semua dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('0 belum dibaca'), findsOneWidget);
    expect(find.text('Tandai semua dibaca'), findsNothing);
    verify(() => repo.markAllRead()).called(1);
  });

  testWidgets('tandai dibaca ditolak server -> kembali belum dibaca', (
    tester,
  ) async {
    when(() => repo.list()).thenAnswer(
      (_) async => Ok([_n('1', 'Pengingat masuk', DateTime.now())]),
    );
    when(() => repo.markAllRead())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);
    await tester.tap(find.text('Tandai semua dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('1 belum dibaca'), findsOneWidget);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6)); // tutup toast
  });

  testWidgets('kosong -> pesan belum ada notifikasi', (tester) async {
    when(() => repo.list()).thenAnswer((_) async => const Ok([]));
    await pump(tester);
    expect(find.text('Belum ada notifikasi.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.list()).thenAnswer((_) async => const Err(NetworkFailure()));
    await pump(tester);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
