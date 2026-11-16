import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_entities.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_repository.dart';
import 'package:mestakara_hr_mobile/features/overtime/presentation/screens/overtime_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements OvertimeRepository {}

OvertimeEntry _entry(String id, String status, {String source = 'mobile'}) =>
    OvertimeEntry(
      id: id,
      date: DateTime(2026, 11, 14),
      startTime: '16:00',
      endTime: '19:00',
      hours: 3,
      description: 'Rekap data absensi',
      type: 'Reguler',
      source: source,
      status: status,
    );

OvertimeMonth _month(List<OvertimeEntry> items) => OvertimeMonth(
  totalHours: 4.5,
  count: items.length,
  maxHoursPerDay: 4,
  maxHoursPerWeek: 18,
  estimatedPay: 0,
  rulesNote: 'Maksimal 4 jam per hari.',
  items: items,
);

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(
      OvertimeSubmission(
        date: DateTime(2026),
        startTime: '16:00',
        endTime: '18:00',
        description: '-',
      ),
    );
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [overtimeRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: OvertimeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan rekap dan catatan lembur', (tester) async {
    when(() => repo.month(any())).thenAnswer(
      (_) async => Ok(
        _month([
          _entry('1', 'pending'),
          _entry('2', 'approved', source: 'admin'),
        ]),
      ),
    );

    await pump(tester);

    expect(find.text('4.5 jam'), findsOneWidget);
    expect(find.text('2 kali · Lembur reguler'), findsOneWidget);
    expect(find.text('16.00 – 19.00'), findsNWidgets(2));
    expect(find.text('3 jam'), findsNWidgets(2));
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Diinput Admin SDM'), findsOneWidget);
    expect(find.text('Maksimal 4 jam per hari.'), findsOneWidget);
  });

  testWidgets('bulan tanpa lembur -> pesan kosong', (tester) async {
    when(() => repo.month(any())).thenAnswer((_) async => Ok(_month([])));

    await pump(tester);

    expect(find.text('Belum ada lembur di bulan ini.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.month(any()))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });

  testWidgets('form tanpa keterangan -> pesan validasi, tidak terkirim', (
    tester,
  ) async {
    when(() => repo.month(any())).thenAnswer((_) async => Ok(_month([])));

    await pump(tester);
    await tester.tap(find.text('Catat Lembur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Pengajuan'));
    await tester.pumpAndSettle();

    expect(find.text('Keterangan wajib diisi.'), findsOneWidget);
    verifyNever(() => repo.create(any()));
  });
}
