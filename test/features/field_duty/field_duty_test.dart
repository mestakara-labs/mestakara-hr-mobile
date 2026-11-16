import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/field_duty/data/field_duty_mapper.dart';
import 'package:mestakara_hr_mobile/features/field_duty/domain/field_duty_entities.dart';
import 'package:mestakara_hr_mobile/features/field_duty/presentation/field_duty_controller.dart';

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

  test('FieldDutyController menghasilkan payload yang sama seperti sebelumnya', () {
    final c = FieldDutyController();
    c.destination.text = 'Kantor Dinas';
    c.agenda.text = 'Koordinasi';
    expect(c.isComplete, isFalse);
    c.setEstimatedEnd(const TimeOfDay(hour: 9, minute: 5));
    expect(c.isComplete, isTrue);
    expect(c.toPayload()['estimated_end'], '09:05');
    c.dispose();
  });
}
