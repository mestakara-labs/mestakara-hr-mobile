import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/formatters.dart';
import '../../../shared/widgets/widgets.dart';
import '../attendance_api.dart';
import '../attendance_models.dart';
import '../attendance_queue.dart';
import '../widgets/history_widgets.dart';

/// Tab "Riwayat Absen" (HIST-01, HIST-02).
///
/// Data bulan diambil dari server, lalu digabung dengan absen yang masih ada
/// di antrean HP agar status "Menunggu"/"Ditolak" ikut terlihat.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

/// Filter tanda di daftar harian.
const _flagFilters = {
  'all': 'Semua tanda',
  'outside_area': 'Di luar area',
  'offline': 'Offline',
  'by_supervisor': 'Oleh atasan',
};

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _filter = 'all';

  void _shiftMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final key = Fmt.apiMonth(_month);
    final history = ref.watch(historyProvider(key));
    final queue = ref.watch(queueProvider).value ?? [];
    final isCurrentMonth = key == Fmt.apiMonth(DateTime.now());

    return TabPage(
      title: 'Riwayat Absen',
      onRefresh: () async => ref.invalidate(historyProvider(key)),
      children: [
        _monthPicker(isCurrentMonth),
        const SizedBox(height: 12),
        AsyncView(
          value: history,
          onRetry: () => ref.invalidate(historyProvider(key)),
          builder: (data) {
            final days = mergeQueue(data.days, queue, _month)
                .where((d) => _filter == 'all' || d.flags.contains(_filter))
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SummaryCard(summary: data.summary),
                Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 12),
                  child: Row(
                    children: [
                      Expanded(child: Text('Detail Harian', style: AppText.sectionTitle)),
                      _filterButton(),
                    ],
                  ),
                ),
                if (days.isEmpty) const EmptyView('Belum ada absen pada bulan ini.'),
                for (final d in days) ...[
                  DayTile(
                    day: d,
                    onTap: d.hasClock || d.code != 'L'
                        ? () => context.push('/history/${Fmt.apiDate(d.date)}')
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _monthPicker(bool isCurrentMonth) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    child: Row(
      children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shiftMonth(-1)),
        Expanded(
          child: Text(Fmt.monthYear(_month), textAlign: TextAlign.center, style: AppText.custom(15, FontWeight.w700)),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: isCurrentMonth ? null : () => _shiftMonth(1),
        ),
      ],
    ),
  );

  Widget _filterButton() => PopupMenuButton<String>(
    initialValue: _filter,
    onSelected: (v) => setState(() => _filter = v),
    itemBuilder: (_) => [
      for (final e in _flagFilters.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Text(_flagFilters[_filter]!, style: AppText.custom(12, FontWeight.w600)),
    ),
  );
}

/// Gabungkan riwayat server dengan absen sendiri yang masih di antrean HP.
/// Hari yang punya absen di antrean diberi status Menunggu/Ditolak (HIST-02).
List<HistoryDay> mergeQueue(List<HistoryDay> days, List<QueuedEvent> queue, DateTime month) {
  final result = [...days];
  final mine = queue.where(
    (e) => e.kind == 'self' && e.deviceTime.year == month.year && e.deviceTime.month == month.month,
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
