import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/clock_rules.dart';

void main() {
  group('clockAction', () {
    test('belum siap → mengambil lokasi / lokasi gagal', () {
      for (final phase in [ClockPhase.checking, ClockPhase.locating]) {
        expect(clockAction(phase: phase, isFieldDuty: false, insideArea: true), ClockAction.locating);
      }
      expect(
        clockAction(phase: ClockPhase.failed, isFieldDuty: true, insideArea: true),
        ClockAction.locationFailed,
      );
    });

    test('siap → dinas luar / luar area / dalam area', () {
      expect(
        clockAction(phase: ClockPhase.ready, isFieldDuty: true, insideArea: false),
        ClockAction.fieldDuty,
      );
      expect(
        clockAction(phase: ClockPhase.ready, isFieldDuty: false, insideArea: false),
        ClockAction.outsideArea,
      );
      expect(
        clockAction(phase: ClockPhase.ready, isFieldDuty: false, insideArea: true),
        ClockAction.insideArea,
      );
    });
  });

  group('canSubmitClock', () {
    test('hanya saat lokasi siap', () {
      for (final phase in [ClockPhase.checking, ClockPhase.locating, ClockPhase.failed]) {
        expect(canSubmitClock(phase: phase, isFieldDuty: false, fieldDutyComplete: false), isFalse);
      }
      expect(canSubmitClock(phase: ClockPhase.ready, isFieldDuty: false, fieldDutyComplete: false), isTrue);
    });

    test('Dinas Luar butuh isian wajib lengkap', () {
      expect(canSubmitClock(phase: ClockPhase.ready, isFieldDuty: true, fieldDutyComplete: false), isFalse);
      expect(canSubmitClock(phase: ClockPhase.ready, isFieldDuty: true, fieldDutyComplete: true), isTrue);
    });
  });

  test('lokasi palsu memblokir kecuali pemeriksaan integritas dimatikan', () {
    expect(blocksMockedLocation(isMocked: true, skipIntegrityCheck: false), isTrue);
    expect(blocksMockedLocation(isMocked: true, skipIntegrityCheck: true), isFalse);
    expect(blocksMockedLocation(isMocked: false, skipIntegrityCheck: false), isFalse);
  });
}
