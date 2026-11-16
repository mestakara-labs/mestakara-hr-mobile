import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/core/formatters.dart';
import 'package:mestakara_hr_mobile/features/payroll/data/payroll_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/payroll/domain/payroll_entities.dart';
import 'package:mestakara_hr_mobile/features/payroll/domain/payroll_repository.dart';
import 'package:mestakara_hr_mobile/features/payroll/presentation/screens/payslips_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements PayrollRepository {}

Payslip _slip(String period, String label, num net) => Payslip(
  period: period,
  periodLabel: label,
  isLocked: true,
  scheme: 'Harian (Casual)',
  hke: 22,
  presentDays: 21,
  earnings: const [],
  deductions: const [],
  grossPay: net + 300000,
  totalDeductions: 300000,
  netPay: net,
  bankName: 'Bank Mandiri',
  bankAccountMasked: '•••• 4821',
  bankHolder: 'Siti',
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
        overrides: [payrollRepositoryProvider.overrideWithValue(repo)],
        // TabPage tidak membawa Scaffold (disediakan MainShell di aplikasi).
        child: const MaterialApp(home: Scaffold(body: PayslipsScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan slip terbaru dan riwayat', (tester) async {
    when(() => repo.list()).thenAnswer(
      (_) async => Ok(
        PayslipList(
          items: [
            _slip('2026-10', 'Oktober 2026', 4200000),
            _slip('2026-09', 'September 2026', 4100000),
          ],
        ),
      ),
    );

    await pump(tester);

    expect(find.text('Upah Diterima · Oktober 2026'), findsOneWidget);
    // Nominal terbaru tampil di kartu hijau dan di baris riwayat.
    expect(find.text(Fmt.rupiah(4200000)), findsNWidgets(2));
    expect(find.text('September 2026'), findsOneWidget);
  });

  testWidgets('tombol mata menyembunyikan nominal upah (PAY-06)', (
    tester,
  ) async {
    when(() => repo.list()).thenAnswer(
      (_) async =>
          Ok(PayslipList(items: [_slip('2026-10', 'Oktober 2026', 4200000)])),
    );

    await pump(tester);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pumpAndSettle();

    expect(find.text(Fmt.rupiah(4200000)), findsNothing);
    // Kartu: upah diterima, upah & tunjangan, potongan; riwayat: 1 baris.
    expect(find.text('Rp••••••'), findsNWidgets(4));
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('belum ada slip -> pesan kosong', (tester) async {
    when(
      () => repo.list(),
    ).thenAnswer((_) async => const Ok(PayslipList(items: [])));

    await pump(tester);

    expect(find.text('Belum ada slip upah yang dikunci.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(
      () => repo.list(),
    ).thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
