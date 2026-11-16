import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../data/home_repository_impl.dart';
import '../domain/home_entities.dart';
import '../domain/usecases/home_rules.dart';

/// State beranda. Kegagalan muncul sebagai AsyncValue.error berisi Failure
/// (ditampilkan oleh AsyncView).

final todayProvider = FutureProvider.autoDispose<TodayInfo>(
  (ref) async => (await ref.watch(homeRepositoryProvider).today()).valueOrThrow,
);

/// Jadwal Senin–Minggu pekan ini.
final weekScheduleProvider = FutureProvider.autoDispose<List<WeekDay>>((ref) async {
  final week = weekOf(DateTime.now());
  return (await ref.watch(homeRepositoryProvider).week(week.monday, week.sunday)).valueOrThrow;
});

final subordinateCountsProvider = FutureProvider.autoDispose<SubordinateCounts>(
  (ref) async => (await ref.watch(homeRepositoryProvider).subordinateCounts()).valueOrThrow,
);

/// Menjadwalkan pengingat absen masuk/pulang 14 hari ke depan (NOTIF-01).
/// Dipanggil sekali saat beranda dibuka oleh pengguna yang absen sendiri.
final shiftRemindersProvider = FutureProvider.autoDispose<void>((ref) async {
  final now = DateTime.now();
  final range = (await ref
          .watch(sharedScheduleRepositoryProvider)
          .range(now, now.add(const Duration(days: 14))))
      .valueOrThrow;
  await ref.read(reminderSchedulerProvider).scheduleShiftReminders(range.days);
});
