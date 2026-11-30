import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';

/// Kartu "Panel Admin Sub Unit" / "Panel Superadmin" di Beranda (desain
/// page 09 & 10). Menu tampil sesuai ability peran web akun ini.
class AdminPanelCard extends ConsumerWidget {
  const AdminPanelCard({super.key, required this.admin});

  final AdminAccess admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = admin.can(AdminAbility.attendanceView)
        ? ref.watch(adminOverviewProvider(null))
        : null;
    final o = overview?.value;
    final superadmin = admin.isSuperadmin;

    MenuTile tile(IconData icon, String label, String route, {String? note}) =>
        MenuTile(
          icon: icon,
          title: label,
          subtitle: note,
          iconColor: AppColors.indigo,
          iconBackground: AppColors.indigoSoft,
          onTap: () => context.push(route),
        );

    String? pending(int? n, String extra) =>
        n == null ? null : '$n karyawan menunggu · $extra';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(
                icon: Icons.admin_panel_settings_outlined,
                color: AppColors.indigo,
                background: AppColors.indigoSoft,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      superadmin ? 'Panel Superadmin' : 'Panel Admin Sub Unit',
                      style: AppText.cardTitle,
                    ),
                    Text(
                      o == null
                          ? (admin.subUnitName ?? 'Seluruh sub unit')
                          : superadmin
                          ? '${o.subUnitCount} sub unit · ${o.employeeCount} karyawan'
                          : admin.hasNoManagedEmployees
                          ? 'Belum ada karyawan yang dikelola'
                          // Karyawan dikelola boleh berada di sub unit lain.
                          : o.subUnitCount > 1
                          ? '${o.employeeCount} karyawan dikelola · ${o.subUnitCount} sub unit'
                          : '${o.subUnitName ?? admin.subUnitName ?? '-'} · '
                                '${o.employeeCount} karyawan dikelola',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              StatusPill(superadmin ? 'Superadmin' : 'Admin', tone: Tone.indigo),
            ],
          ),
          if (overview != null) ...[
            const SizedBox(height: 12),
            if (o != null) ...[
              Text('Absensi hari ini · ${Fmt.dayDate(o.date)}', style: AppText.caption),
              const SizedBox(height: 6),
              AttendanceCountsRow(counts: o.today),
            ] else if (overview.hasError)
              Text(
                'Ringkasan gagal dimuat. Tarik layar untuk memuat ulang.',
                style: AppText.caption,
              )
            else
              const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 8),
          if (admin.can(AdminAbility.attendanceView))
            tile(Icons.groups_outlined, 'Data Absensi', '/admin/attendance'),
          if (admin.can(AdminAbility.manualClock))
            tile(Icons.how_to_reg_outlined, 'Absenkan Karyawan', '/admin/clock'),
          if (admin.can(AdminAbility.attendanceView))
            tile(Icons.summarize_outlined, 'Rekap Absensi', '/admin/recap/attendance'),
          if (admin.can(AdminAbility.overtimeRecap))
            tile(Icons.more_time, 'Rekap Lembur', '/admin/recap/overtime'),
          if (admin.can(AdminAbility.payroll))
            tile(Icons.payments_outlined, 'Rekap Upah', '/admin/recap/payroll'),
          if (admin.can(AdminAbility.leaveVerify))
            tile(
              Icons.fact_check_outlined,
              'Approval Izin',
              '/admin/approval/leave',
              note: pending(o?.pendingLeave, 'bisa sekaligus'),
            ),
          if (admin.can(AdminAbility.overtimeApproval))
            tile(
              Icons.task_alt,
              'Approval Lembur',
              '/admin/approval/overtime',
              note: pending(o?.pendingOvertime, 'dapat disesuaikan'),
            ),
        ],
      ),
    );
  }
}

/// Empat angka kehadiran: Hadir · Terlambat · Izin/Sakit · Belum absen.
class AttendanceCountsRow extends StatelessWidget {
  const AttendanceCountsRow({super.key, required this.counts});

  final AttendanceCounts counts;

  @override
  Widget build(BuildContext context) {
    Widget cell(int value, String label, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text('$value', style: AppText.custom(18, FontWeight.w700, color)),
            FittedBox(child: Text(label, style: AppText.caption)),
          ],
        ),
      ),
    );
    return Row(
      children: [
        cell(counts.present, 'Hadir', AppColors.primary),
        const SizedBox(width: 6),
        cell(counts.late, 'Terlambat', AppColors.orange),
        const SizedBox(width: 6),
        cell(counts.permitSick, 'Izin/Sakit', AppColors.blue),
        const SizedBox(width: 6),
        cell(counts.notClocked, 'Belum absen', AppColors.red),
      ],
    );
  }
}
