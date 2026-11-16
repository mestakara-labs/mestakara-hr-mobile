import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/data/proxy_attendance_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_repository.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/presentation/screens/select_subordinates_screen.dart';
import 'package:mestakara_hr_mobile/shared/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRepo extends Mock implements ProxyAttendanceRepository {}

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
    registerFallbackValue(SubordinateFilter.all);
  });

  setUp(() => repo = _MockRepo());

  void answer(Result<SubordinatePage> result) => when(
    () => repo.subordinates(
      filter: any(named: 'filter'),
      search: any(named: 'search'),
      page: any(named: 'page'),
    ),
  ).thenAnswer((_) async => result);

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [proxyAttendanceRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SelectSubordinatesScreen(asTab: true)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan bawahan, jumlah per filter, dan memilih bawahan', (tester) async {
    answer(Ok(SubordinatePage(
      items: [
        subordinate('1', 'Andi Saputra'),
        subordinate('2', 'Sari Dewi', clockIn: clockAt(7)),
      ],
      currentPage: 1,
      lastPage: 1,
      counts: const {
        SubordinateFilter.notClockedIn: 8,
        SubordinateFilter.notClockedOut: 16,
        SubordinateFilter.all: 24,
      },
    )));

    await pump(tester);

    verify(
      () => repo.subordinates(filter: SubordinateFilter.notClockedIn, search: '', page: 1),
    ).called(1);
    expect(find.text('Belum masuk · 8'), findsOneWidget);
    expect(find.text('Belum pulang · 16'), findsOneWidget);
    expect(find.text('Andi Saputra'), findsOneWidget);
    expect(find.text('Pemetik · Regu Petik A'), findsOneWidget);
    expect(find.text('Sudah diabsen Budi S.'), findsOneWidget);
    expect(find.text('Masuk 07.00'), findsOneWidget);
    expect(find.text('Menampilkan 2 dari 8'), findsOneWidget);
    expect(find.text('Lanjut (0 bawahan)'), findsOneWidget);

    // "Pilih semua" hanya memilih yang belum diabsen.
    await tester.tap(find.text('Pilih semua'));
    await tester.pump();
    expect(find.text('Lanjut (1 bawahan)'), findsOneWidget);
    expect(find.text('1 bawahan dipilih · diabsenkan dengan GPS Anda'), findsOneWidget);
  });

  testWidgets('daftar kosong -> pesan kosong', (tester) async {
    answer(const Ok(SubordinatePage(items: [], currentPage: 1, lastPage: 1, counts: {})));

    await pump(tester);

    expect(find.text('Tidak ada bawahan pada filter ini.'), findsOneWidget);
    expect(find.text('Lanjut (0 bawahan)'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan kegagalan dan coba lagi', (tester) async {
    answer(const Err(NetworkFailure()));

    await pump(tester);

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);

    answer(const Ok(SubordinatePage(items: [], currentPage: 1, lastPage: 1, counts: {})));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada bawahan pada filter ini.'), findsOneWidget);
  });
}
