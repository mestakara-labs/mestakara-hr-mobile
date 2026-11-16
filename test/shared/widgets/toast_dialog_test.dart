import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mestakara_hr_mobile/app/theme.dart';
import 'package:mestakara_hr_mobile/shared/widgets/widgets.dart';

/// Layar uji dengan satu tombol yang menjalankan [onTap].
Widget _host(void Function(BuildContext) onTap) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(onPressed: () => onTap(context), child: const Text('buka')),
    ),
  ),
);

BoxDecoration _cardDecoration(WidgetTester tester) => tester
    .widget<Container>(
      find.descendant(of: find.byType(ToastCard), matching: find.byType(Container)).first,
    )
    .decoration! as BoxDecoration;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('toast (sama dengan toast web)', () {
    testWidgets('showMessage biasa = toast sukses hijau dengan ikon centang', (tester) async {
      await tester.pumpWidget(_host((c) => showMessage(c, 'Pengajuan dibatalkan.')));
      await tester.tap(find.text('buka'));
      await tester.pump();

      expect(find.text('Pengajuan dibatalkan.'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      final d = _cardDecoration(tester);
      expect(d.color, AppColors.primarySoft);
      expect(d.borderRadius, BorderRadius.circular(12));
      expect(d.boxShadow, AppShadows.elevation2);
    });

    testWidgets('error: true = toast merah dengan ikon segi delapan', (tester) async {
      await tester.pumpWidget(_host((c) => showMessage(c, 'Gagal', error: true)));
      await tester.tap(find.text('buka'));
      await tester.pump();

      expect(find.byIcon(Icons.dangerous_outlined), findsOneWidget);
      expect(_cardDecoration(tester).color, AppColors.redSoft);
      final text = tester.widget<Text>(find.text('Gagal'));
      expect(text.style!.color, AppColors.dangerText);
    });

    testWidgets('info & peringatan memakai warna status masing-masing, plus deskripsi', (tester) async {
      await tester.pumpWidget(
        _host((c) => showToast(c, 'Info', type: ToastType.info, description: 'Detail')),
      );
      await tester.tap(find.text('buka'));
      await tester.pump();
      expect(_cardDecoration(tester).color, AppColors.infoSoft);
      expect(find.text('Detail'), findsOneWidget);

      await tester.pumpWidget(_host((c) => showToast(c, 'Awas', type: ToastType.warning)));
      await tester.tap(find.text('buka'));
      await tester.pump();
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('hilang sendiri setelah 4 detik', (tester) async {
      await tester.pumpWidget(_host((c) => showMessage(c, 'Sebentar')));
      await tester.tap(find.text('buka'));
      await tester.pump();
      expect(find.text('Sebentar'), findsOneWidget);

      // Hitungan 4 detik mulai setelah animasi muncul selesai.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Sebentar'), findsNothing);
    });
  });

  group('dialog (design system)', () {
    testWidgets('konfirmasi: tombol utama → true, gaya radius 24 & Elevation/3', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host((c) async => result = await showConfirmDialog(
          c,
          title: 'Setujui pengajuan?',
          message: 'Siti · Cuti Tahunan',
          confirmLabel: 'Setujui',
          icon: Icons.task_alt_rounded,
          tone: DialogTone.success,
        )),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();

      expect(find.text('Setujui pengajuan?'), findsOneWidget);
      expect(find.text('Siti · Cuti Tahunan'), findsOneWidget);
      final box = tester
          .widgetList<Container>(
            find.descendant(of: find.byType(AppDialog), matching: find.byType(Container)),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.boxShadow != null);
      expect(box.borderRadius, BorderRadius.circular(24));
      expect(box.boxShadow, AppShadows.elevation3);

      await tester.tap(find.text('Setujui'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.byType(AppDialog), findsNothing);
    });

    testWidgets('konfirmasi: batal → false; latar diketuk tidak menutup', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host((c) async => result = await showConfirmDialog(
          c,
          title: 'Batalkan pengajuan?',
          confirmLabel: 'Batalkan',
          cancelLabel: 'Tidak',
          destructive: true,
        )),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(5, 5)); // latar gelap
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsOneWidget);

      await tester.tap(find.text('Tidak'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('info: tertutup dengan tombol Tutup', (tester) async {
      await tester.pumpWidget(
        _host((c) => showInfoDialog(c, title: 'Bantuan', message: 'Hubungi Admin SDM.')),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      expect(find.text('Hubungi Admin SDM.'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsNothing);
    });
  });
}
