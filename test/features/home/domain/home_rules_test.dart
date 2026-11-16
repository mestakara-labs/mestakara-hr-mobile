import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/home/domain/home_entities.dart';
import 'package:mestakara_hr_mobile/features/home/domain/usecases/home_rules.dart';
import 'package:mestakara_hr_mobile/features/home/domain/usecases/service_menu.dart';

Capabilities _caps({
  bool self = false,
  bool subordinates = false,
  bool approve = false,
  bool selfService = false,
}) => Capabilities(
  canClockSelf: self,
  canClockForSubordinates: subordinates,
  canApprove: approve,
  canSelfService: selfService,
);

const _shift = TodayShift(
  name: 'Pagi',
  startTime: '08:00',
  endTime: '16:00',
  checkinOpen: '07:30',
  checkinClose: '08:10',
  checkoutOpen: '16:00',
  checkoutClose: '20:00',
);

TodayInfo _today({TodayShift? shift = _shift, bool clockedIn = false, bool clockedOut = false}) {
  final clock = TodayClock(time: DateTime(2026, 11, 16, 7, 52), label: 'Tepat waktu');
  return TodayInfo(
    shift: shift,
    clockIn: clockedIn ? clock : null,
    clockOut: clockedOut ? clock : null,
    presentDays: 0,
    lateMinutes: 0,
    outsideArea: 0,
    recentEvents: const [],
    fromCache: false,
  );
}

void main() {
  group('homeModeOf', () {
    test('absen sendiri didahulukan, lalu atasan, lalu tanpa absen', () {
      expect(homeModeOf(_caps(self: true, subordinates: true)), HomeMode.selfClock);
      expect(homeModeOf(_caps(subordinates: true)), HomeMode.supervisor);
      expect(homeModeOf(_caps(approve: true, selfService: true)), HomeMode.noAttendance);
    });
  });

  group('todayClockAction', () {
    test('tanpa shift → libur, walau ada absen', () {
      expect(todayClockAction(_today(shift: null, clockedIn: true)), TodayClockAction.dayOff);
    });

    test('belum masuk → masuk; sudah masuk → pulang; keduanya → selesai', () {
      expect(todayClockAction(_today()), TodayClockAction.clockIn);
      expect(todayClockAction(_today(clockedIn: true)), TodayClockAction.clockOut);
      expect(
        todayClockAction(_today(clockedIn: true, clockedOut: true)),
        TodayClockAction.done,
      );
    });
  });

  group('dayPartOf', () {
    test('batas jam 11, 15, 19', () {
      DayPart at(int h, [int m = 0]) => dayPartOf(DateTime(2026, 11, 16, h, m));
      expect(at(0), DayPart.morning);
      expect(at(10, 59), DayPart.morning);
      expect(at(11), DayPart.noon);
      expect(at(14, 59), DayPart.noon);
      expect(at(15), DayPart.afternoon);
      expect(at(18, 59), DayPart.afternoon);
      expect(at(19), DayPart.night);
      expect(at(23, 59), DayPart.night);
    });
  });

  group('weekOf', () {
    test('Senin–Minggu pekan berjalan, tanpa jam', () {
      // 18 Nov 2026 = Rabu.
      final w = weekOf(DateTime(2026, 11, 18, 14, 30));
      expect(w.monday, DateTime(2026, 11, 16));
      expect(w.sunday, DateTime(2026, 11, 22));
    });

    test('Senin & Minggu memetakan ke pekan yang sama; lintas bulan', () {
      expect(weekOf(DateTime(2026, 11, 16)).monday, DateTime(2026, 11, 16));
      expect(weekOf(DateTime(2026, 11, 22, 23)).monday, DateTime(2026, 11, 16));
      // 1 Nov 2026 = Minggu → Senin 26 Okt.
      final w = weekOf(DateTime(2026, 11, 1));
      expect(w.monday, DateTime(2026, 10, 26));
      expect(w.sunday, DateTime(2026, 11, 1));
    });
  });

  group('homeServices', () {
    test('karyawan Casual (absen sendiri) tanpa layanan tahap 2', () {
      expect(homeServices(_caps(self: true)), [
        HomeService.history,
        HomeService.schedule,
        HomeService.pending,
        HomeService.profile,
      ]);
    });

    test('atasan yang hanya mengabsenkan bawahan', () {
      expect(homeServices(_caps(subordinates: true)), [
        HomeService.proxy,
        HomeService.recorded,
        HomeService.pending,
        HomeService.profile,
      ]);
    });

    test('atasan dengan layanan mandiri & persetujuan', () {
      expect(homeServices(_caps(subordinates: true, selfService: true, approve: true)), [
        HomeService.proxy,
        HomeService.recorded,
        HomeService.pending,
        HomeService.leave,
        HomeService.overtime,
        HomeService.payslips,
        HomeService.approvals,
        HomeService.profile,
      ]);
    });

    test('8 ikon sudah penuh → Profil & Akun tidak ditambahkan', () {
      final items = homeServices(
        _caps(self: true, subordinates: true, selfService: true, approve: true),
      );
      expect(items, hasLength(maxHomeServices));
      expect(items, isNot(contains(HomeService.profile)));
      expect(items.first, HomeService.proxy);
    });
  });
}
