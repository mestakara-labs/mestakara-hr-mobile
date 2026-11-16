import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../data/schedule_repository_impl.dart';
import '../domain/schedule_entities.dart';

/// Rentang kalender untuk bulan [month]: dari Senin minggu pertama sampai
/// Minggu minggu terakhir (agar tanggal bulan sebelah ikut tampil).
({DateTime from, DateTime to}) calendarRange(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  return (
    from: first.subtract(Duration(days: first.weekday - 1)),
    to: last.add(Duration(days: 7 - last.weekday)),
  );
}

/// Jadwal satu bulan kalender. Kunci: "yyyy-MM".
/// Kegagalan muncul sebagai AsyncValue.error berisi Failure (ditampilkan
/// oleh AsyncView).
final monthScheduleProvider = FutureProvider.family<ScheduleRange, String>((ref, month) async {
  final range = calendarRange(DateTime.parse('$month-01'));
  final result = (await ref.watch(scheduleRepositoryProvider).range(range.from, range.to))
      .valueOrThrow;

  // Jadwalkan ulang pengingat absen dari jadwal terbaru (NOTIF-01).
  await ref.read(reminderSchedulerProvider).scheduleShiftReminders(result.days);
  return result;
});
