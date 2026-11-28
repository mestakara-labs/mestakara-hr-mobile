import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';
import '../widgets/admin_widgets.dart';
import 'admin_attendance_screen.dart' show attendanceStatus;

/// Detail Absensi Karyawan per bulan (desain page 09): tingkat hadir,
/// jumlah kerja/izin-sakit/tidak hadir, lalu rincian harian. Hanya baca.
class AdminEmployeeAttendanceScreen extends ConsumerStatefulWidget {
  const AdminEmployeeAttendanceScreen({
    super.key,
    required this.employeeId,
    this.employee,
  });

  final String employeeId;

  /// Identitas dari layar sebelumnya (opsional, untuk kepala layar).
  final AdminEmployee? employee;

  @override
  ConsumerState<AdminEmployeeAttendanceScreen> createState() => _State();
}

class _State extends ConsumerState<AdminEmployeeAttendanceScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  Widget build(BuildContext context) {
    final e = widget.employee;
    final data = ref.watch(
      employeeAttendanceProvider((employeeId: widget.employeeId, month: _month)),
    );
    return SubPage(
      title: 'Detail Absensi',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (e != null)
            AppCard(
              child: Row(
                children: [
                  InitialsAvatar(e.initials, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: AppText.cardTitle),
                        Text(
                          [e.positionTitle, e.workGroupName].whereType<String>().join(' · '),
                          style: AppText.caption,
                        ),
                        Text(
                          [if (e.nik != null) 'NIK ${e.nik}', e.subUnitName]
                              .whereType<String>()
                              .join(' · '),
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  if (e.statusShort != null) StatusPill(e.statusShort!, tone: Tone.neutral),
                ],
              ),
            ),
          const SizedBox(height: 12),
          MonthPickerBar(month: _month, onChanged: (m) => setState(() => _month = m)),
          const SizedBox(height: 12),
          AsyncView(
            value: data,
            onRetry: () => ref.invalidate(employeeAttendanceProvider),
            builder: _content,
          ),
        ],
      ),
    );
  }

  Widget _content(EmployeeAttendance a) {
    Widget stat(int v, String label) => Expanded(
      child: Column(
        children: [
          Text('$v', style: AppText.custom(18, FontWeight.w700)),
          Text(label, style: AppText.caption),
        ],
      ),
    );
    final extras = [
      if (a.late > 0) 'Terlambat ${a.late}×',
      if (a.outsideArea > 0) 'Luar area ${a.outsideArea}×',
      if (a.overtimeMinutes > 0) 'Lembur ${minutesLabel(a.overtimeMinutes)}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tingkat hadir', style: AppText.small),
              Text(
                '${a.rate.toStringAsFixed(1).replaceAll('.', ',')}%',
                style: AppText.display(28),
              ),
              Text('${a.present} dari ${a.workDays} hari kerja', style: AppText.small),
              const SizedBox(height: 12),
              Row(
                children: [
                  stat(a.present, 'Kerja'),
                  stat(a.permitSickLeave, 'Izin/Sakit'),
                  stat(a.absent, 'Tidak hadir'),
                ],
              ),
              if (extras.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(extras.join(' · '), style: AppText.caption),
              ],
            ],
          ),
        ),
        const SectionHeader('Detail Harian'),
        if (a.items.isEmpty) const EmptyView('Belum ada data di bulan ini.'),
        for (final r in a.items) _DayRow(record: r),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final (label, tone) = attendanceStatus(r);
    final time = r.clockIn == null && r.clockOut == null
        ? 'Tidak masuk kerja'
        : '${hm(r.clockIn)} – ${hm(r.clockOut)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Column(
                children: [
                  Text('${r.date.day}', style: AppText.custom(17, FontWeight.w700)),
                  Text(
                    Fmt.weekdayShort(r.date).toUpperCase(),
                    style: AppText.custom(9, FontWeight.w600, AppColors.textSubtle),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(time, style: AppText.custom(14, FontWeight.w600)),
                  if (r.attendanceCode != null)
                    Text('Kode ${r.attendanceCode}', style: AppText.caption),
                ],
              ),
            ),
            StatusPill(label, tone: tone),
          ],
        ),
      ),
    );
  }
}
