import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/admin/data/admin_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/admin/domain/admin_entities.dart';
import 'package:mestakara_hr_mobile/features/admin/domain/admin_repository.dart';
import 'package:mestakara_hr_mobile/features/admin/presentation/widgets/admin_panel_card.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AdminRepository {}

AdminOverview _overview({int? pendingLeave, int? pendingOvertime}) => AdminOverview(
  date: DateTime(2026, 11, 3),
  subUnitName: 'Kebun Kertamanah',
  subUnitCount: 1,
  employeeCount: 142,
  today: const AttendanceCounts(present: 118, late: 9, permitSick: 6, notClocked: 9),
  bySubUnit: const [],
  pendingLeave: pendingLeave,
  pendingOvertime: pendingOvertime,
);

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester, AdminAccess admin) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [adminRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AdminPanelCard(admin: admin))),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Admin Sub Unit: ringkasan + menu sesuai ability (tanpa approval/upah)', (
    tester,
  ) async {
    when(() => repo.overview(date: any(named: 'date'))).thenAnswer((_) async => Ok(_overview()));

    await pump(
      tester,
      const AdminAccess(
        role: 'Admin Sub Unit',
        subUnitName: 'Kebun Kertamanah',
        abilities: {'rekap-hadir.lihat', 'absen-manual.kelola', 'lembur.rekap'},
      ),
    );

    expect(find.text('Panel Admin Sub Unit'), findsOneWidget);
    expect(find.text('Kebun Kertamanah · 142 karyawan dikelola'), findsOneWidget);
    expect(find.text('118'), findsOneWidget);
    expect(find.text('Data Absensi'), findsOneWidget);
    expect(find.text('Absenkan Karyawan'), findsOneWidget);
    expect(find.text('Rekap Lembur'), findsOneWidget);
    expect(find.text('Approval Izin'), findsNothing);
    expect(find.text('Approval Lembur'), findsNothing);
    expect(find.text('Rekap Upah'), findsNothing);
  });

  testWidgets('Superadmin: menu approval & upah dengan jumlah menunggu', (tester) async {
    when(() => repo.overview(date: any(named: 'date'))).thenAnswer(
      (_) async => Ok(_overview(pendingLeave: 5, pendingOvertime: 10)),
    );

    await pump(
      tester,
      const AdminAccess(
        role: 'Superadmin',
        abilities: {
          'rekap-hadir.lihat', 'absen-manual.kelola', 'pengajuan.verifikasi',
          'lembur.approval', 'lembur.sesuaikan', 'lembur.rekap', 'upah.kelola',
        },
      ),
    );

    expect(find.text('Panel Superadmin'), findsOneWidget);
    expect(find.text('Rekap Upah'), findsOneWidget);
    expect(find.text('5 karyawan menunggu · bisa sekaligus'), findsOneWidget);
    expect(find.text('10 karyawan menunggu · dapat disesuaikan'), findsOneWidget);
  });
}
