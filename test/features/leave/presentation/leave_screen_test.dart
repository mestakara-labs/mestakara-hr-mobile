import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/leave/data/leave_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_repository.dart';
import 'package:mestakara_hr_mobile/features/leave/presentation/screens/leave_screen.dart';
import 'package:mestakara_hr_mobile/shared/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements LeaveRepository {}

const _summary = LeaveSummary(
  year: 2026,
  leaveDaysUsed: 5,
  permitDaysUsed: 2,
  pendingDays: 3,
  byType: [
    LeaveTypeTotal(name: 'Cuti Tahunan', days: 5),
    LeaveTypeTotal(name: 'Sakit', days: 2),
    LeaveTypeTotal(name: 'Datang Terlambat', days: 0, hours: 2),
  ],
  permitsThisMonth: 0,
  minNoticeDays: 3,
);

LeaveRequest _request(String id, String status) => LeaveRequest(
  id: id,
  kind: 'leave',
  type: 'Cuti Tahunan',
  startDate: DateTime(2026, 11, 11),
  endDate: DateTime(2026, 11, 13),
  allDay: true,
  durationDays: 3,
  durationHours: 0,
  reason: 'Acara keluarga',
  status: status,
  submittedAt: DateTime(2026, 11, 4),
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
        overrides: [leaveRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: LeaveScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan akumulasi (bukan sisa cuti) dan riwayat', (
    tester,
  ) async {
    when(() => repo.summary()).thenAnswer((_) async => const Ok(_summary));
    when(() => repo.requests()).thenAnswer(
      (_) async => Ok([_request('L1', 'pending'), _request('L2', 'approved')]),
    );

    await pump(tester);

    expect(find.text('Akumulasi Izin & Cuti 2026'), findsOneWidget);
    expect(find.textContaining('Sisa'), findsNothing);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('hari cuti'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('hari izin'), findsOneWidget);
    expect(find.text('5 hari'), findsOneWidget); // Cuti Tahunan
    expect(find.text('2 hari'), findsOneWidget); // Sakit
    expect(find.text('2 jam'), findsOneWidget); // Datang Terlambat
    expect(find.text('Cuti Tahunan · 3 hari'), findsNWidgets(2));
    expect(find.text('Disetujui'), findsWidgets);
  });

  testWidgets('filter "Menunggu" hanya menampilkan pengajuan menunggu', (
    tester,
  ) async {
    when(() => repo.summary()).thenAnswer((_) async => const Ok(_summary));
    when(() => repo.requests()).thenAnswer(
      (_) async => Ok([_request('L1', 'pending'), _request('L2', 'approved')]),
    );

    await pump(tester);
    // 'Menunggu' juga muncul di kartu ringkasan; ambil yang di baris filter.
    await tester.tap(
      find.descendant(
        of: find.byType(FilterPills<String>),
        matching: find.text('Menunggu'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cuti Tahunan · 3 hari'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.summary()).thenAnswer(
      (_) async => const Err(NetworkFailure()),
    );
    when(() => repo.requests()).thenAnswer((_) async => const Ok([]));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
