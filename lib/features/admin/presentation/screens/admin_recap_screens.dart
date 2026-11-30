import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/admin_entities.dart';
import '../../domain/admin_repository.dart';
import '../admin_providers.dart';
import '../widgets/admin_widgets.dart';

/// Rekap Absensi, Rekap Lembur, Rekap Upah (desain page 10 "Rekap Absensi,
/// Lembur & Upah"): per periode bulan, total + per sub unit, unduh file.

String _pct(num v) => '${v.toStringAsFixed(1).replaceAll('.', ',')}%';

/// Juta: 58400000 → "Rp58,4 jt".
String _jt(num v) => v.abs() >= 1000000
    ? '${v < 0 ? '−' : ''}Rp${(v.abs() / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt'
    : Fmt.rupiah(v);

/// Seperti [_jt]; null (biaya tidak dihitung) → "-".
String _jtN(num? v) => v == null ? '-' : _jt(v);

Widget _bigCard(String label, String value, String sub) => AppCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.small),
      Text(value, style: AppText.display(28)),
      Text(sub, style: AppText.small),
    ],
  ),
);

Widget _stats(List<(String, String)> items) => Row(
  children: [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) const SizedBox(width: 8),
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(child: Text(items[i].$1, style: AppText.custom(15, FontWeight.w700))),
              Text(items[i].$2, style: AppText.caption),
            ],
          ),
        ),
      ),
    ],
  ],
);

Widget _unitRow(String name, String sub, String value) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: AppCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppText.custom(14, FontWeight.w700)),
              Text(sub, style: AppText.caption),
            ],
          ),
        ),
        Text(value, style: AppText.custom(14, FontWeight.w700, AppColors.primary)),
      ],
    ),
  ),
);

/// Kerangka bersama: judul, pemilih bulan, isi, tombol unduh.
class _RecapPage<T> extends ConsumerStatefulWidget {
  const _RecapPage({
    required this.title,
    required this.provider,
    required this.builder,
    required this.download,
    required this.downloadLabel,
    required this.reload,
    this.note,
  });

  final String title;
  final AsyncValue<T> Function(WidgetRef ref, DateTime month) provider;
  final Widget Function(T data) builder;
  final AdminDownload Function(DateTime month) download;
  final String downloadLabel;

  /// Muat ulang data (tombol "Coba lagi").
  final void Function(WidgetRef ref) reload;
  final String? note;

  @override
  ConsumerState<_RecapPage<T>> createState() => _RecapPageState<T>();
}

class _RecapPageState<T> extends ConsumerState<_RecapPage<T>> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  Widget build(BuildContext context) {
    final value = widget.provider(ref, _month);
    return SubPage(
      title: widget.title,
      bottom: DownloadButton(label: widget.downloadLabel, what: widget.download(_month)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MonthPickerBar(month: _month, onChanged: (m) => setState(() => _month = m)),
          const SizedBox(height: 12),
          AsyncView(
            value: value,
            onRetry: () => widget.reload(ref),
            builder: widget.builder,
          ),
          if (widget.note != null) ...[
            const SizedBox(height: 8),
            Text(widget.note!, style: AppText.caption, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}

/// Rekap Absensi (rekap-hadir.lihat).
class AdminAttendanceRecapScreen extends StatelessWidget {
  const AdminAttendanceRecapScreen({super.key});

  @override
  Widget build(BuildContext context) => _RecapPage<AttendanceRecapSummary>(
    title: 'Rekap Absensi',
    provider: (ref, m) => ref.watch(attendanceRecapProvider(monthRange(m))),
    download: (m) => AttendanceRecapDownload(monthRange(m).from, monthRange(m).to),
    downloadLabel: 'Unduh Rekap Absensi (Excel)',
    reload: (ref) => ref.invalidate(attendanceRecapProvider),
    builder: (s) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bigCard(
          'Tingkat kehadiran',
          _pct(s.attendanceRate),
          '${s.presentDays} dari ${s.scheduledDays} hari kerja',
        ),
        const SizedBox(height: 8),
        _stats([
          ('${s.permit}', 'Izin'),
          ('${s.sick}', 'Sakit'),
          ('${s.withoutNotice}', 'Mangkir'),
        ]),
        const SectionHeader('Rekap per Sub Unit'),
        if (s.bySubUnit.isEmpty) const EmptyView('Belum ada data.'),
        for (final u in s.bySubUnit)
          _unitRow(
            u.name,
            '${u.employees} karyawan · Izin ${u.permit} · Sakit ${u.sick} · '
                'Mangkir ${u.withoutNotice}',
            _pct(u.attendanceRate),
          ),
      ],
    ),
  );
}

/// Rekap Lembur (lembur.rekap) — hanya lembur yang disetujui.
class AdminOvertimeRecapScreen extends StatelessWidget {
  const AdminOvertimeRecapScreen({super.key});

  @override
  Widget build(BuildContext context) => _RecapPage<OvertimeRecapSummary>(
    title: 'Rekap Lembur',
    provider: (ref, m) => ref.watch(overtimeRecapProvider(monthRange(m))),
    download: (m) => OvertimeRecapDownload(monthRange(m).from, monthRange(m).to),
    downloadLabel: 'Unduh Rekap Lembur (Excel)',
    reload: (ref) => ref.invalidate(overtimeRecapProvider),
    note: 'Lembur hanya diajukan oleh jabatan Mandor / BRM-5 ke atas untuk '
        'diri sendiri & bawahannya. Upah lembur tidak mencakup Karyawan '
        'Tetap & PKWT.',
    builder: (s) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bigCard(
          'Total lembur disetujui',
          minutesLabel(s.totalMinutes),
          '${s.overtimeCount} lembur · ${s.employeesCount} karyawan',
        ),
        const SizedBox(height: 8),
        _stats([
          (_jtN(s.totalCost), 'Upah lembur'),
          (
            '${s.avgHoursPerEmployee.toStringAsFixed(1).replaceAll('.', ',')} jam',
            'Rata-rata/org',
          ),
        ]),
        const SectionHeader('Lembur per Sub Unit'),
        if (s.bySubUnit.isEmpty) const EmptyView('Belum ada lembur disetujui.'),
        for (final u in s.bySubUnit)
          _unitRow(u.name, '${u.employees} org · ${_jtN(u.cost)}', minutesLabel(u.minutes)),
      ],
    ),
  );
}

/// Rekap Upah (upah.kelola). Setiap akses dicatat di log audit.
class AdminPayrollRecapScreen extends StatelessWidget {
  const AdminPayrollRecapScreen({super.key});

  @override
  Widget build(BuildContext context) => _RecapPage<PayrollRecap>(
    title: 'Rekap Upah',
    provider: (ref, m) => ref.watch(payrollRecapProvider(m)),
    download: PayrollPdfDownload.new,
    downloadLabel: 'Unduh Daftar Upah (PDF)',
    reload: (ref) => ref.invalidate(payrollRecapProvider),
    note: 'Data upah bersifat rahasia. Setiap akses ke rekap upah dicatat di log audit.',
    builder: (p) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: StatusPill(
            p.isLocked ? 'Dikunci' : 'Belum dikunci',
            tone: p.isLocked ? Tone.green : Tone.orange,
          ),
        ),
        const SizedBox(height: 8),
        _bigCard(
          'Total upah dibayarkan · ${p.employees} karyawan',
          Fmt.rupiah(p.net),
          'Bruto ${_jt(p.gross)}',
        ),
        const SizedBox(height: 8),
        _stats([
          (_jt(p.basePay), 'Upah pokok'),
          (_jt(p.overtimePay), 'Lembur'),
          (_jt(-p.deductions), 'Potongan'),
        ]),
        const SectionHeader('Upah per Sub Unit'),
        if (p.bySubUnit.isEmpty) const EmptyView('Belum ada data upah.'),
        for (final u in p.bySubUnit) _unitRow(u.name, '${u.employees} karyawan', _jt(u.net)),
      ],
    ),
  );
}
