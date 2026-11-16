import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mestakara_hr_mobile/features/field_duty/domain/field_duty_entities.dart';
import 'package:mestakara_hr_mobile/shared/data/field_duty_mapper.dart';
import 'package:mestakara_hr_mobile/shared/widgets/field_duty_form.dart';

void main() {
  group('FieldDutyInfo.isComplete', () {
    test('kosong -> belum lengkap', () {
      expect(const FieldDutyInfo().isComplete, isFalse);
    });

    test('tanpa estimasi selesai -> belum lengkap', () {
      expect(
        const FieldDutyInfo(destination: 'Dinas', agenda: 'Rapat').isComplete,
        isFalse,
      );
    });

    test('tujuan, agenda, estimasi terisi -> lengkap', () {
      expect(
        const FieldDutyInfo(
          destination: 'Dinas',
          agenda: 'Rapat',
          estimatedEnd: '15:00',
        ).isComplete,
        isTrue,
      );
    });

    test('isian hanya spasi tidak dihitung', () {
      expect(
        const FieldDutyInfo(
          destination: '  ',
          agenda: 'Rapat',
          estimatedEnd: '15:00',
        ).isComplete,
        isFalse,
      );
    });
  });

  test('fieldDutyToJson: trim & opsional kosong jadi null', () {
    expect(
      fieldDutyToJson(
        const FieldDutyInfo(
          destination: ' Dinas Pariwisata ',
          agenda: 'Rapat',
          party: '  ',
          estimatedEnd: '15:30',
        ),
      ),
      {
        'destination': 'Dinas Pariwisata',
        'agenda': 'Rapat',
        'party': null,
        'estimated_end': '15:30',
        'letter_number': null,
        'attachment_name': null,
      },
    );
  });

  test('jam estimasi selesai: TimeOfDay <-> "HH:mm"', () {
    expect(hhmm(const TimeOfDay(hour: 9, minute: 5)), '09:05');
    expect(timeOfDayFromHhmm('15:30'), const TimeOfDay(hour: 15, minute: 30));
    expect(timeOfDayFromHhmm(null), isNull);
    expect(timeOfDayFromHhmm('x'), isNull);
  });

  // Isian dinas luar kini disimpan ClockController sebagai FieldDutyInfo
  // (pengganti FieldDutyController).
  group('FieldDutyForm', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<List<FieldDutyInfo>> pump(WidgetTester tester, FieldDutyInfo value) async {
      final changes = <FieldDutyInfo>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: FieldDutyForm(value: value, onChanged: changes.add),
            ),
          ),
        ),
      );
      return changes;
    }

    testWidgets('isian teks diteruskan sebagai FieldDutyInfo; jam & lampiran tetap', (tester) async {
      final changes = await pump(
        tester,
        const FieldDutyInfo(estimatedEnd: '09:05', attachmentName: 'surat.pdf'),
      );

      await tester.enterText(find.byType(TextField).at(0), 'Kantor Dinas');
      await tester.enterText(find.byType(TextField).at(1), 'Koordinasi');

      final last = changes.last;
      expect(last.destination, 'Kantor Dinas');
      expect(last.agenda, 'Koordinasi');
      expect(last.estimatedEnd, '09:05');
      expect(last.attachmentName, 'surat.pdf');
      expect(last.isComplete, isTrue);
      expect(fieldDutyToJson(last)['estimated_end'], '09:05');
    });

    testWidgets('isian sebelumnya tampil lagi saat form dibuka kembali', (tester) async {
      await pump(
        tester,
        const FieldDutyInfo(destination: 'Dinas Pariwisata', agenda: 'Rapat', estimatedEnd: '15:00'),
      );

      expect(find.text('Dinas Pariwisata'), findsOneWidget);
      expect(find.text('Rapat'), findsOneWidget);
      expect(find.text('15.00 WIB'), findsOneWidget);
      expect(find.text('Lampirkan surat tugas (PDF/JPG, opsional)'), findsOneWidget);
    });
  });
}
