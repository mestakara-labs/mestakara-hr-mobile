import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';
import '../widgets/admin_panel_card.dart';
import '../widgets/admin_widgets.dart';

/// Data Absensi (desain page 09 "Data Absensi Sub Unit" & page 10 "Data
/// Absensi Seluruh Karyawan").
///
/// Ringkasan hari itu (Hadir · Terlambat · Izin/Sakit · Belum absen),
/// kehadiran per sub unit (Superadmin), cari, chip filter, dan daftar
/// karyawan. Ketuk karyawan → Detail Absensi. Admin Sub Unit hanya melihat
/// karyawan yang dikelolanya (diisi Superadmin di web, dibatasi server);
/// karyawan itu boleh berada di sub unit lain.
class AdminAttendanceScreen extends ConsumerStatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  ConsumerState<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends ConsumerState<AdminAttendanceScreen> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  AttendanceFilter _filter = AttendanceFilter.all;
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(currentUserProvider).admin;
    final overview = ref.watch(adminOverviewProvider(_date));
    final records = ref.watch(
      attendanceRecordsProvider((date: _date, filter: _filter, search: _search)),
    );
    final o = overview.value;
    final canClock = admin?.can(AdminAbility.manualClock) ?? false;
    final superadmin = admin?.isSuperadmin ?? false;
    // Admin Sub Unit lama: daftar karyawan dikelola belum diisi Superadmin.
    final noneManaged = admin?.hasNoManagedEmployees ?? false;

    return SubPage(
      title: 'Data Absensi',
      bottom: canClock
          ? AppButton(
              label: o == null
                  ? 'Absenkan Karyawan'
                  : 'Absenkan Karyawan (${o.today.notClocked} belum absen)',
              icon: Icons.how_to_reg_outlined,
              onPressed: () => context.push('/admin/clock'),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  superadmin
                      ? 'Semua sub unit${o == null ? '' : ' (${o.subUnitCount})'}'
                      : (o?.subUnitCount ?? 0) > 1
                      ? 'Karyawan dikelola di ${o!.subUnitCount} sub unit'
                      : 'Sub unit: ${admin?.subUnitName ?? '-'}',
                  style: AppText.small,
                ),
              ),
              StatusPill(
                superadmin ? 'Superadmin' : 'Akses Admin',
                tone: Tone.indigo,
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickDate,
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16),
                const SizedBox(width: 6),
                Text(Fmt.dayDate(_date), style: AppText.custom(14, FontWeight.w700)),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (o != null) AttendanceCountsRow(counts: o.today),
          // Superadmin, atau Admin Sub Unit yang karyawan dikelolanya
          // tersebar di lebih dari satu sub unit.
          if (o != null && (superadmin || o.subUnitCount > 1) && o.bySubUnit.isNotEmpty) ...[
            const SectionHeader('Kehadiran per Sub Unit'),
            AppCard(
              child: Column(
                children: [
                  for (final u in o.bySubUnit)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(u.name, style: AppText.body)),
                          Text(
                            '${u.counts.present}/${u.employees} hadir',
                            style: AppText.custom(13, FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => setState(() => _search = v.trim()),
            decoration: InputDecoration(
              hintText: 'Cari nama, NIK, atau kelompok kerja',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _search = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          FilterPills<AttendanceFilter>(
            options: {
              AttendanceFilter.all: 'Semua',
              AttendanceFilter.late: o == null ? 'Terlambat' : 'Terlambat · ${o.today.late}',
              AttendanceFilter.absent:
                  o == null ? 'Belum absen' : 'Belum absen · ${o.today.notClocked}',
              AttendanceFilter.outsideArea:
                  o == null ? 'Luar area' : 'Luar area · ${o.today.outsideArea}',
              AttendanceFilter.bySupervisor: 'Oleh atasan',
            },
            selected: _filter,
            onSelected: (f) => setState(() => _filter = f),
          ),
          const SizedBox(height: 12),
          AsyncView(
            value: records,
            onRetry: () => ref.invalidate(attendanceRecordsProvider),
            builder: (page) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page.items.isEmpty)
                  noneManaged
                      ? const EmptyView(noManagedEmployeesText)
                      : const EmptyView('Tidak ada data absensi.'),
                for (final r in page.items) _RecordRow(record: r),
                if (page.hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Menampilkan ${page.items.length} dari ${page.total}. '
                      'Persempit dengan pencarian atau filter.',
                      style: AppText.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 8),
                if (!superadmin && !noneManaged)
                  Text(
                    'Hanya karyawan yang Anda kelola yang ditampilkan.',
                    style: AppText.caption,
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu karyawan: nama, jabatan · status, jam masuk–pulang, status.
class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final e = r.employee;
    final (label, tone) = attendanceStatus(r);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        onTap: e == null
            ? null
            : () => context.push(
                '/admin/employees/${e.id}',
                extra: e,
              ),
        child: Row(
          children: [
            InitialsAvatar(e?.initials ?? '?', size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e?.name ?? '-', style: AppText.custom(14, FontWeight.w700)),
                  Text(
                    [
                      e?.positionTitle,
                      e?.statusShort,
                    ].whereType<String>().join(' · '),
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${hm(r.clockIn)}  –  ${hm(r.clockOut)}',
                    style: AppText.custom(12, FontWeight.w600, AppColors.textMuted),
                  ),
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

/// Label & warna status satu hari absensi.
(String, Tone) attendanceStatus(AttendanceRecord r) {
  final note = r.clockInNote;
  if (r.flags.contains('outside_area')) return ('Luar area', Tone.orange);
  if (r.recordedByType == 'supervisor') return ('Oleh atasan', Tone.blue);
  if (r.recordedByType == 'admin') return ('Oleh admin', Tone.blue);
  if (note?.code == 'absent') {
    return r.attendanceCode == null ? ('Belum absen', Tone.red) : ('Tidak masuk', Tone.red);
  }
  switch (r.attendanceCode) {
    case 'I':
      return ('Izin', Tone.blue);
    case 'S':
      return ('Izin Sakit', Tone.blue);
    case 'C':
      return ('Cuti', Tone.blue);
    case 'L':
      return ('Libur', Tone.neutral);
    case 'M':
      return ('Mangkir', Tone.red);
  }
  if (note?.code == 'late') return ('Terlambat ${note!.minutes} mnt', Tone.orange);
  if (r.clockIn != null) return ('Hadir', Tone.green);
  return ('Belum absen', Tone.red);
}
