import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/labels/schedule_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/schedule_entities.dart';
import '../schedule_providers.dart';

/// Layar "Jadwal Shift" (SCH-01).
///
/// Isi: kelompok kerja, kalender satu bulan (kode P/L), rincian hari yang
/// dipilih (jam shift & jendela absen), dan hari libur mendatang.
/// Data disimpan di HP sehingga tetap tampil saat offline.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  String get _monthKey => Fmt.apiMonth(_month);

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(monthScheduleProvider(_monthKey));

    return TabPage(
      title: 'Jadwal Shift',
      onRefresh: () => ref.refresh(monthScheduleProvider(_monthKey).future),
      children: [
        AsyncView(
          value: schedule,
          onRetry: () => ref.invalidate(monthScheduleProvider(_monthKey)),
          builder: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WorkGroupCard(data: data),
              const SizedBox(height: 16),
              _calendar(data),
              const SizedBox(height: 16),
              _DayDetail(day: data.dayOf(_selected), date: _selected),
              const SectionHeader('Hari Libur Mendatang'),
              if (data.holidays.isEmpty) const EmptyView('Tidak ada hari libur dalam waktu dekat.'),
              for (final h in data.holidays) ...[_HolidayTile(holiday: h), const SizedBox(height: 10)],
            ],
          ),
        ),
      ],
    );
  }

  Widget _calendar(ScheduleRange data) {
    const weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final range = calendarRange(_month);
    final cells = <DateTime>[
      for (var d = range.from; !d.isAfter(range.to); d = d.add(const Duration(days: 1))) d,
    ];
    // Kode shift yang muncul bulan ini, untuk legenda.
    final legend = <String, ScheduleDay>{
      for (final d in data.days.where((d) => d.date.month == _month.month)) d.shiftCode: d,
    };

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _changeMonth(-1)),
              Expanded(
                child: Text(Fmt.monthYear(_month), textAlign: TextAlign.center, style: AppText.cardTitle),
              ),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _changeMonth(1)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final (i, w) in weekdays.indexed)
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: AppText.custom(11, FontWeight.w500, i >= 5 ? AppColors.red : AppColors.textSubtle),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.95,
            children: [
              for (final date in cells)
                _DayCell(
                  date: date,
                  day: data.dayOf(date),
                  inMonth: date.month == _month.month,
                  selected: DateUtils.isSameDay(date, _selected),
                  onTap: () => setState(() => _selected = date),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final d in legend.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: d.isOff ? AppColors.red : AppColors.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      d.isOff ? '${d.shiftCode} · Libur' : '${d.shiftCode} · ${d.shiftName} ${d.hours}',
                      style: AppText.caption,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu hijau gelap berisi kelompok kerja dan lokasi absen.
class _WorkGroupCard extends StatelessWidget {
  const _WorkGroupCard({required this.data});

  final ScheduleRange data;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GreenHeader(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kelompok Kerja', style: AppText.custom(12, FontWeight.w400, AppColors.primaryBorder)),
                    const SizedBox(height: 2),
                    Text(data.workGroupName, style: AppText.custom(16, FontWeight.w700, Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                      'Lokasi absen: ${data.locationNames.join(', ')}',
                      style: AppText.custom(12, FontWeight.w400, Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
                child: Text('Tersimpan', style: AppText.custom(11, FontWeight.w600, Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu kotak tanggal di kalender.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final ScheduleDay? day;
  final bool inMonth;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOff = day?.isOff ?? false;
    final Color bg;
    final Color fg;
    if (selected) {
      bg = AppColors.primary;
      fg = Colors.white;
    } else if (!inMonth) {
      bg = AppColors.surfaceSunken;
      fg = AppColors.textFaint;
    } else if (isOff) {
      bg = AppColors.redSoft;
      fg = AppColors.red;
    } else {
      bg = AppColors.primarySoft;
      fg = AppColors.primaryDark;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${date.day}', style: AppText.custom(14, FontWeight.w700, fg)),
            Text(day?.shiftCode ?? '', style: AppText.custom(10, FontWeight.w600, fg)),
          ],
        ),
      ),
    );
  }
}

/// Rincian hari yang dipilih: shift, toleransi, jendela masuk & pulang.
class _DayDetail extends StatelessWidget {
  const _DayDetail({required this.day, required this.date});

  final ScheduleDay? day;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final d = day;
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(Fmt.dayDate(date), style: AppText.custom(15, FontWeight.w700))),
              if (isToday) const StatusPill('Hari ini'),
            ],
          ),
          const SizedBox(height: 12),
          if (d == null)
            Text('Jadwal belum tersedia.', style: AppText.small)
          else if (d.isOff)
            _shiftBox(
              code: d.shiftCode,
              title: d.holidayName ?? 'Libur',
              subtitle: 'Tidak ada jadwal kerja',
              color: AppColors.red,
              background: AppColors.redSoft,
            )
          else ...[
            _shiftBox(
              code: d.shiftCode,
              title: 'Shift ${d.shiftName} · ${d.hours}',
              subtitle: d.onTimeUntil == null
                  ? 'Toleransi terlambat ${d.lateToleranceMinutes ?? 0} mnt'
                  : 'Tepat waktu sampai ${d.onTimeUntil!.replaceAll(':', '.')} · '
                        'toleransi ${d.lateToleranceMinutes ?? 0} mnt',
              color: AppColors.primary,
              background: AppColors.primarySoft,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _windowBox('Jendela masuk', d.checkinWindow)),
                const SizedBox(width: 10),
                Expanded(child: _windowBox('Jendela pulang', d.checkoutWindow)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _shiftBox({
    required String code,
    required String title,
    required String subtitle,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
            child: Text(code, style: AppText.custom(16, FontWeight.w700, Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.custom(15, FontWeight.w600)),
                Text(subtitle, style: AppText.small),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _windowBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 2),
          Text(value, style: AppText.custom(15, FontWeight.w700)),
        ],
      ),
    );
  }
}

class _HolidayTile extends StatelessWidget {
  const _HolidayTile({required this.holiday});

  final Holiday holiday;

  @override
  Widget build(BuildContext context) {
    // Cuti bersama oranye, libur nasional merah (sesuai desain).
    final tone = holiday.type.toLowerCase().contains('cuti') ? Tone.orange : Tone.red;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(10)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${holiday.date.day}', style: AppText.custom(16, FontWeight.w700, tone.foreground)),
                Text(
                  DateFormat('MMM', 'id_ID').format(holiday.date).toUpperCase(),
                  style: AppText.custom(9, FontWeight.w600, tone.foreground),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(holiday.name, style: AppText.custom(14, FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${DateFormat('EEEE', 'id_ID').format(holiday.date)} · ${holiday.type}', style: AppText.small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
