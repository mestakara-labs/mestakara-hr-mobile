import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/approval/data/approval_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_entities.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_repository.dart';
import 'package:mestakara_hr_mobile/features/approval/presentation/screens/approvals_screen.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ApprovalRepository {}

const _summary = ApprovalSummary(
  pending: 1,
  pendingLeave: 0,
  pendingPermit: 1,
  approvedThisMonth: 4,
  rejectedThisMonth: 1,
  teamOnLeaveToday: 2,
);

ApprovalItem _item() => ApprovalItem(
  id: 'A1',
  employeeName: 'Siti Aminah',
  employeePosition: 'Pemetik Teh',
  employeeNik: '123',
  subUnitName: 'Kebun A',
  request: LeaveRequest(
    id: 'L1',
    kind: 'permit',
    type: 'Keperluan Keluarga',
    startDate: DateTime(2026, 11, 11),
    endDate: DateTime(2026, 11, 13),
    allDay: true,
    durationDays: 3,
    durationHours: 0,
    reason: 'Acara keluarga',
    status: 'pending',
    submittedAt: DateTime.now().subtract(const Duration(hours: 3)),
  ),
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
        overrides: [approvalRepositoryProvider.overrideWithValue(repo)],
        // Dialog konfirmasi memakai ctx.pop() go_router.
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/approvals',
            routes: [
              GoRoute(
                path: '/approvals',
                builder: (_, _) => const ApprovalsScreen(),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan ringkasan dan kartu pengajuan', (tester) async {
    when(() => repo.list('pending')).thenAnswer(
      (_) async => Ok(ApprovalList(summary: _summary, items: [_item()])),
    );

    await pump(tester);

    expect(find.text('Menunggu Persetujuan Anda'), findsOneWidget);
    expect(find.text('Menunggu · 1'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Izin Keperluan Keluarga · 3 hari'), findsOneWidget);
    expect(find.text('Pemetik Teh · 3 jam lalu'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget); // badge jenis
    expect(find.textContaining('cuti'), findsNothing);
  });

  testWidgets('daftar kosong -> "Tidak ada pengajuan."', (tester) async {
    when(() => repo.list('pending')).thenAnswer(
      (_) async => const Ok(ApprovalList(summary: _summary, items: [])),
    );

    await pump(tester);

    expect(find.text('Tidak ada pengajuan.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(() => repo.list('pending'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });

  testWidgets(
    'Setujui -> konfirmasi -> keputusan terkirim & daftar dimuat ulang',
    (tester) async {
      when(() => repo.list('pending')).thenAnswer(
        (_) async => Ok(ApprovalList(summary: _summary, items: [_item()])),
      );
      when(() => repo.approve('A1', note: any(named: 'note')))
          .thenAnswer((_) async => const Ok(null));

      await pump(tester);
      await tester.tap(find.text('Setujui'));
      await tester.pumpAndSettle();
      // Tombol "Setujui" di dialog konfirmasi.
      await tester.tap(find.widgetWithText(TextButton, 'Setujui'));
      await tester.pumpAndSettle();

      verify(() => repo.approve('A1', note: null)).called(1);
      expect(
        find.text('Disetujui. Diteruskan ke Superadmin untuk persetujuan akhir.'),
        findsOneWidget,
      );
      // Sekali saat dibuka, sekali lagi setelah disetujui.
      verify(() => repo.list('pending')).called(2);
    },
  );

  testWidgets('Setujui gagal (sudah diputuskan) -> pesan backend tampil', (
    tester,
  ) async {
    when(() => repo.list('pending')).thenAnswer(
      (_) async => Ok(ApprovalList(summary: _summary, items: [_item()])),
    );
    when(() => repo.approve('A1', note: any(named: 'note'))).thenAnswer(
      (_) async => const Err(
        ServerFailure('Pengajuan sudah diputuskan.', statusCode: 422),
      ),
    );

    await pump(tester);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Setujui'));
    await tester.pumpAndSettle();

    expect(find.text('Pengajuan sudah diputuskan.'), findsOneWidget);
    verify(() => repo.list('pending')).called(1);
  });
}
