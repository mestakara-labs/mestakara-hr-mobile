import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/core/platform/device_integrity.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/clock_rules.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/submit_clock.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/attendance_labels.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/attendance_providers.dart';
import 'package:mestakara_hr_mobile/features/attendance/presentation/clock_controller.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/field_duty/domain/field_duty_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/domain/wellbeing_entities.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockIntegrity extends Mock implements DeviceIntegrity {}

class _MockSubmit extends Mock implements SubmitClock {}

const _user = AppUser(
  id: 'u1',
  name: 'Siti',
  username: 'siti',
  email: 'siti@example.com',
  nik: '1',
  registrationNumber: '1',
  positionName: 'Pemetik',
  subUnitName: 'Afdeling A',
  employmentStatus: 'Karyawan Tetap',
  workGroupName: 'Regu A',
  supervisorName: 'Budi',
  capabilities: Capabilities(
    canClockSelf: true,
    canClockForSubordinates: false,
    canApprove: false,
    canSelfService: true,
  ),
);

const _rooted = IntegrityResult(rooted: true, emulator: false, mockedLocation: false, developerMode: false);
const _farFix = GpsFix(latitude: -6.80, longitude: 107.65, accuracyM: 10, isMocked: false);

ClockOutcome _outcome() => ClockOutcome(
  isClockIn: true,
  time: DateTime(2026, 11, 16, 7, 46),
  status: SendStatus.sent,
  isOffline: false,
  locationLabel: 'Kebun Blok A · dalam area',
);

void main() {
  late _MockIntegrity integrity;
  late _MockSubmit submit;
  late ProviderContainer container;
  late GpsBestFix gps;
  late Future<List<WorkLocation>> Function() locations;
  late bool skipIntegrity;
  const type = ClockEventType.clockIn;

  setUpAll(() => registerFallbackValue(
    const ClockRequest(
      userId: '',
      type: ClockEventType.clockIn,
      fix: fixA,
      area: AreaCheck(nearest: null, distanceM: 0, inside: false),
      integrity: {},
      online: true,
    ),
  ));

  setUp(() {
    integrity = _MockIntegrity();
    submit = _MockSubmit();
    when(() => integrity.check()).thenAnswer((_) async => IntegrityResult.safe);
    locations = () async => [blokA];
    skipIntegrity = false;
    gps = ({onProgress}) async {
      onProgress?.call(1, const GpsFix(latitude: -6.7712, longitude: 107.6107, accuracyM: 18, isMocked: false));
      onProgress?.call(2, fixA);
      return fixA;
    };
  });

  tearDown(() => container.dispose());

  ClockController controller([ClockEventType t = type]) {
    container = ProviderContainer(
      // Riverpod 3 mengulang provider yang gagal (±38 detik) sebelum
      // `.future` selesai; di tes langsung gagal saja.
      retry: (_, _) => null,
      overrides: [
        deviceIntegrityProvider.overrideWithValue(integrity),
        // Lewat closure agar tes boleh mengganti [gps] setelah provider dibaca.
        gpsBestFixProvider.overrideWith(
          (ref) => ({onProgress}) => gps(onProgress: onProgress),
        ),
        workLocationsProvider.overrideWith((ref) => locations()),
        skipIntegrityCheckProvider.overrideWith((ref) => skipIntegrity),
        submitClockProvider.overrideWithValue(submit),
        currentUserProvider.overrideWithValue(_user),
      ],
    );
    // autoDispose: tahan provider tetap hidup selama tes, seperti layar yang membukanya.
    container.listen(clockControllerProvider(t), (_, _) {});
    return container.read(clockControllerProvider(t).notifier);
  }

  ClockState state([ClockEventType t = type]) => container.read(clockControllerProvider(t));

  group('start', () {
    test('lokasi kerja gagal dimuat → tetap siap absen, lalu diambil ulang saat dicoba lagi', () async {
      var calls = 0;
      locations = () async {
        calls++;
        if (calls == 1) throw const NetworkFailure();
        return [blokA];
      };
      final c = controller();

      expect(await c.start(), isNull);
      expect(state().phase, ClockPhase.ready);
      expect(state().locations, isEmpty); // server yang memutuskan area

      // Hasil gagal tidak "terkunci" di provider: percobaan berikutnya mengambil ulang.
      expect(await c.start(), isNull);
      expect(calls, 2);
      expect(state().locations, [blokA]);
    });

    test('periksa HP → cari GPS (dengan progres) → siap, di dalam area', () async {
      final c = controller();
      final phases = <ClockPhase>[];
      final progress = <int>[];
      container.listen(clockControllerProvider(type), (_, next) {
        if (phases.isEmpty || phases.last != next.phase) phases.add(next.phase);
        if (progress.isEmpty || progress.last != next.samplesDone) progress.add(next.samplesDone);
      });

      expect(await c.start(), isNull);

      expect(phases, [ClockPhase.checking, ClockPhase.locating, ClockPhase.ready]);
      expect(progress, [0, 1, 2]);
      final s = state();
      expect(s.fix, fixA);
      expect(s.latest, fixA);
      expect(s.locations, [blokA]);
      expect(s.area!.nearest, blokA);
      expect(s.area!.inside, isTrue);
      expect(s.action, ClockAction.insideArea);
      expect(s.action.label(isClockIn: true), 'Absen Masuk Sekarang');
      expect(s.canSubmit, isTrue);
    });

    test('HP di-root → diblokir, GPS tidak diambil', () async {
      when(() => integrity.check()).thenAnswer((_) async => _rooted);
      var gpsCalled = false;
      gps = ({onProgress}) async {
        gpsCalled = true;
        return fixA;
      };
      final c = controller();

      final blocked = await c.start();

      expect(blocked, same(_rooted));
      expect(gpsCalled, isFalse);
      expect(state().phase, ClockPhase.checking);
      expect(state().canSubmit, isFalse);
    });

    test('lokasi palsu → diblokir dengan tanda lokasi palsu (SEC-02)', () async {
      gps = ({onProgress}) async =>
          const GpsFix(latitude: -6.77, longitude: 107.61, accuracyM: 5, isMocked: true);
      final c = controller();

      final blocked = await c.start();

      expect(blocked!.mockedLocation, isTrue);
      expect(blocked.blockTitle, 'Lokasi palsu');
      expect(state().phase, isNot(ClockPhase.ready));
    });

    test('lokasi palsu tidak memblokir bila pemeriksaan integritas dimatikan', () async {
      skipIntegrity = true;
      gps = ({onProgress}) async =>
          const GpsFix(latitude: -6.7712, longitude: 107.6105, accuracyM: 5, isMocked: true);
      final c = controller();

      expect(await c.start(), isNull);
      expect(state().phase, ClockPhase.ready);
      // Integritas yang dikirim tetap hasil pemeriksaan HP (sama seperti sebelumnya).
      expect(state().integrity.mockedLocation, isFalse);
    });

    test('GPS gagal → tahap gagal dengan pesan; Coba lagi mengulang dari awal', () async {
      gps = ({onProgress}) async => throw GpsException('GPS belum aktif. Nyalakan lokasi di pengaturan HP.');
      final c = controller();

      await c.start();
      expect(state().phase, ClockPhase.failed);
      expect(state().error, 'GPS belum aktif. Nyalakan lokasi di pengaturan HP.');
      expect(state().action.label(isClockIn: true), 'Lokasi belum didapat');
      expect(state().canSubmit, isFalse);

      gps = ({onProgress}) async => fixA;
      await c.start();
      expect(state().phase, ClockPhase.ready);
      expect(state().error, isNull);
    });

    test('lokasi kerja gagal dimuat → tetap boleh absen (server yang memutuskan)', () async {
      locations = () async => throw const NetworkFailure();
      final c = controller();

      await c.start();

      expect(state().phase, ClockPhase.ready);
      expect(state().locations, isEmpty);
      expect(state().area!.nearest, isNull);
      expect(state().action, ClockAction.outsideArea);
      expect(state().canSubmit, isTrue);
    });

    test('di luar area → "Tetap Absen Pulang", tetap boleh dikirim', () async {
      gps = ({onProgress}) async => _farFix;
      const out = ClockEventType.clockOut;

      await controller(out).start();

      final s = state(out);
      expect(s.area!.inside, isFalse);
      expect(s.action.label(isClockIn: false), 'Tetap Absen Pulang');
      expect(s.canSubmit, isTrue);
    });
  });

  group('mode Dinas Luar', () {
    test('tombol aktif hanya bila isian wajib lengkap', () async {
      final c = controller();
      await c.start();

      c.setFieldDuty(true);
      expect(state().action.label(isClockIn: true), 'Absen Masuk Dinas Luar');
      expect(state().canSubmit, isFalse);

      c.setFieldDutyInfo(const FieldDutyInfo(destination: 'Dinas', agenda: 'Rapat', estimatedEnd: '15:00'));
      expect(state().canSubmit, isTrue);

      // Kembali ke Lokasi Kerja: isian disimpan, tombol mengikuti area.
      c.setFieldDuty(false);
      expect(state().action.label(isClockIn: true), 'Absen Masuk Sekarang');
      expect(state().fieldDuty.destination, 'Dinas');
    });
  });

  group('mood & curhat', () {
    test('menekan mood yang sama membatalkan pilihan', () {
      final c = controller();
      c.selectMood(Mood.senang);
      expect(state().mood, Mood.senang);
      c.selectMood(Mood.lelah);
      expect(state().mood, Mood.lelah);
      c.selectMood(Mood.lelah);
      expect(state().mood, isNull);
    });

    test('teks, pilihan cepat (bisa dibatalkan), dan anonim tersimpan', () {
      final c = controller();
      c
        ..setNoteText('Halo')
        ..toggleTag('a')
        ..toggleTag('b')
        ..toggleTag('a')
        ..setAnonymous(true);
      final note = state().note;
      expect(note.text, 'Halo');
      expect(note.tags, {'b'});
      expect(note.anonymous, isTrue);
    });
  });

  group('submit', () {
    test('mengirim isian lengkap; berhasil → tetap "mengirim" sampai pindah layar', () async {
      when(() => submit(any())).thenAnswer((_) async => Ok(_outcome()));
      final c = controller();
      await c.start();
      c
        ..selectMood(Mood.semangat)
        ..setNoteText('Siap kerja')
        ..setFieldDutyInfo(const FieldDutyInfo(destination: 'X', agenda: 'Y', estimatedEnd: '15:00'));

      final result = await c.submit(online: false, shift: shiftPagi);

      expect(result, isA<Ok<ClockOutcome>>());
      expect(state().submitting, isTrue);
      final r = verify(() => submit(captureAny())).captured.single as ClockRequest;
      expect(r.userId, 'u1');
      expect(r.type, ClockEventType.clockIn);
      expect(r.fix, fixA);
      expect(r.area.inside, isTrue);
      expect(r.integrity, IntegrityResult.safe.toJson());
      expect(r.online, isFalse);
      expect(r.shift, shiftPagi);
      expect(r.mood, Mood.semangat);
      expect(r.note!.text, 'Siap kerja');
      // Mode Lokasi Kerja: keterangan dinas luar tidak ikut walau pernah diisi.
      expect(r.fieldDuty, isNull);
    });

    test('mode Dinas Luar → keterangan ikut dikirim', () async {
      when(() => submit(any())).thenAnswer((_) async => Ok(_outcome()));
      final c = controller();
      await c.start();
      const info = FieldDutyInfo(destination: 'X', agenda: 'Y', estimatedEnd: '15:00');
      c
        ..setFieldDuty(true)
        ..setFieldDutyInfo(info);

      await c.submit(online: true);

      final r = verify(() => submit(captureAny())).captured.single as ClockRequest;
      expect(r.fieldDuty, same(info));
    });

    test('gagal disimpan → tombol aktif kembali', () async {
      when(() => submit(any())).thenAnswer((_) async => const Err(UnexpectedFailure()));
      final c = controller();
      await c.start();

      final result = await c.submit(online: true);

      expect(result, isA<Err<ClockOutcome>>());
      expect(state().submitting, isFalse);
      expect(state().canSubmit, isTrue);
    });
  });
}
