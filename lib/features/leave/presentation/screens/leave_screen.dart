import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/labels/leave_request_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/leave_entities.dart';
import '../leave_providers.dart';

/// Halaman Izin & Cuti (desain "Tahap Berikutnya / Izin & Cuti", LEAVE-01).
///
/// Alur: kartu akumulasi izin & cuti tahun ini → tombol Ajukan Izin / Ajukan Cuti → riwayat
/// pengajuan dengan filter status. Pengajuan yang masih menunggu bisa
/// dibatalkan dengan menekan kartunya (LEAVE-06).
class LeaveScreen extends ConsumerStatefulWidget {
  const LeaveScreen({super.key});

  @override
  ConsumerState<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends ConsumerState<LeaveScreen> {
  /// Filter riwayat: all | pending | approved | rejected.
  String _filter = 'all';

  void _reload() {
    ref.invalidate(leaveSummaryProvider);
    ref.invalidate(leaveRequestsProvider);
  }

  /// Buka form. Data dimuat ulang otomatis setelah pengajuan terkirim
  /// (LeaveActions.submit).
  void _openForm(String route) => context.push(route);

  Future<void> _confirmCancel(LeaveRequest r) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.event_busy_outlined,
      tone: DialogTone.danger,
      title: 'Batalkan pengajuan?',
      message: '${r.title}\n${r.periodLabel}',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Tidak',
      destructive: true,
    );
    if (!ok) return;
    final result = await ref.read(leaveActionsProvider).cancel(r.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        showMessage(context, 'Pengajuan dibatalkan.');
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(leaveSummaryProvider);
    final requests = ref.watch(leaveRequestsProvider);

    return SubPage(
      title: 'Izin & Cuti',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AsyncView(value: summary, onRetry: _reload, builder: _summaryCard),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Ajukan Izin',
                  icon: Icons.description_outlined,
                  kind: ButtonKind.soft,
                  onPressed: () => _openForm('/leave/permit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Ajukan Cuti',
                  icon: Icons.edit_calendar_outlined,
                  onPressed: () => _openForm('/leave/annual'),
                ),
              ),
            ],
          ),
          const SectionHeader('Riwayat Pengajuan'),
          FilterPills<String>(
            options: const {
              'all': 'Semua',
              'pending': 'Menunggu',
              'approved': 'Disetujui',
              'rejected': 'Ditolak',
            },
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 12),
          AsyncView(value: requests, onRetry: _reload, builder: _requestList),
        ],
      ),
    );
  }

  /// Kartu akumulasi izin & cuti tahun ini. Bukan saldo: Karyawan Casual
  /// dibayar per hari kerja dan tidak punya hak cuti (keputusan pemilik
  /// 18 Nov 2026).
  Widget _summaryCard(LeaveSummary s) {
    final white70 = AppText.custom(12, FontWeight.w500, Colors.white70);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GreenHeader(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Akumulasi Izin & Cuti ${s.year}', style: white70),
              const SizedBox(height: 10),
              Row(
                children: [
                  _bigStat('${s.leaveDaysUsed}', 'hari cuti'),
                  const SizedBox(width: 24),
                  _bigStat('${s.permitDaysUsed}', 'hari izin'),
                ],
              ),
              const SizedBox(height: 12),
              if (s.byType.isEmpty)
                Text('Belum ada izin atau cuti tahun ini.', style: white70)
              else
                for (final t in s.byType)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(t.name, style: white70)),
                        Text(
                          _typeTotal(t),
                          style: AppText.custom(
                            12,
                            FontWeight.w700,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _miniStat('${s.pendingDays} hari', 'Menunggu'),
                  const SizedBox(width: 8),
                  _miniStat('${s.permitsThisMonth} kali', 'Izin bulan ini'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "2 hari", "3 jam", atau "1 hari 2 jam".
  static String _typeTotal(LeaveTypeTotal t) => [
    if (t.days > 0 || t.hours == 0) '${t.days} hari',
    if (t.hours > 0) '${t.hours} jam',
  ].join(' ');

  Widget _bigStat(String value, String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(value, style: AppText.display(34, Colors.white)),
      const SizedBox(width: 6),
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          label,
          style: AppText.custom(13, FontWeight.w500, Colors.white70),
        ),
      ),
    ],
  );

  Widget _miniStat(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppText.custom(14, FontWeight.w700, Colors.white)),
          Text(
            label,
            style: AppText.custom(11, FontWeight.w400, Colors.white70),
          ),
        ],
      ),
    ),
  );

  Widget _requestList(List<LeaveRequest> all) {
    final items = _filter == 'all'
        ? all
        : all.where((r) => r.status == _filter).toList();
    if (items.isEmpty) return const EmptyView('Belum ada pengajuan.');
    return Column(
      children: [
        for (final r in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RequestCard(
              request: r,
              onTap: r.isPending ? () => _confirmCancel(r) : null,
            ),
          ),
      ],
    );
  }
}

/// Kartu satu pengajuan di riwayat.
class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, this.onTap});

  final LeaveRequest request;
  final VoidCallback? onTap;

  /// Ikon & warna sesuai jenis pengajuan.
  (IconData, Tone) get _icon {
    if (request.isLeave) return (Icons.calendar_month_outlined, Tone.blue);
    if (request.type == 'Sakit') return (Icons.thermostat, Tone.red);
    return (Icons.schedule, Tone.orange);
  }

  /// Baris keterangan bawah, mis. "Diajukan 4 Nov · Menunggu atasan".
  String get _note {
    final r = request;
    return switch (r.status) {
      'pending' =>
        'Diajukan ${Fmt.date(r.submittedAt).replaceAll(' ${r.submittedAt.year}', '')} · '
            '${r.isWaitingHr ? 'Menunggu Admin SDM' : 'Menunggu atasan'} · '
            'ketuk untuk batalkan',
      'approved' =>
        'Disetujui ${r.decidedBy ?? ''}'
            '${r.decidedAt == null ? '' : ' · ${Fmt.date(r.decidedAt!).replaceAll(' ${r.decidedAt!.year}', '')}'}',
      'rejected' => 'Alasan: ${r.rejectReason ?? '-'}',
      _ => 'Dibatalkan',
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _icon;
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(
            icon: icon,
            color: tone.foreground,
            background: tone.background,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.title, style: AppText.cardTitle),
                const SizedBox(height: 2),
                Text(
                  request.periodLabel,
                  style: AppText.custom(
                    12,
                    FontWeight.w500,
                    AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _note,
                  style: AppText.custom(
                    11,
                    FontWeight.w400,
                    request.status == 'rejected'
                        ? AppColors.red
                        : AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
          StatusPill(request.statusLabel, tone: request.statusTone),
        ],
      ),
    );
  }
}
