import '../attendance_entities.dart';

/// Gabungkan riwayat server dengan absen sendiri yang masih di antrean HP.
/// Hari yang punya absen di antrean diberi status Menunggu/Ditolak (HIST-02).
List<HistoryDay> mergeQueue(List<HistoryDay> days, List<QueuedEvent> queue, DateTime month) {
  final result = [...days];
  final mine = queue.where(
    (e) => e.kind == queueKindSelf && e.deviceTime.year == month.year && e.deviceTime.month == month.month,
  );

  for (final e in mine) {
    final date = DateTime(e.deviceTime.year, e.deviceTime.month, e.deviceTime.day);
    final sync = e.status == QueueStatus.rejected ? SyncState.rejected : SyncState.waiting;
    final idx = result.indexWhere((d) => d.date == date);
    final base = idx >= 0
        ? result[idx]
        : HistoryDay(date: date, code: 'K', codeLabel: 'Kerja', flags: const []);
    final updated = base.copyWith(
      sync: sync,
      clockIn: e.isClockIn ? e.deviceTime : null,
      clockOut: e.isClockIn ? null : e.deviceTime,
      flags: e.isOffline && !base.flags.contains('offline') ? [...base.flags, 'offline'] : null,
    );
    if (idx >= 0) {
      result[idx] = updated;
    } else {
      result.add(updated);
    }
  }
  result.sort((a, b) => b.date.compareTo(a.date));
  return result;
}
