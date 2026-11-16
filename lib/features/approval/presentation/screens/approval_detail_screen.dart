import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/labels/leave_request_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/approval_entities.dart';
import '../approval_providers.dart';
import '../widgets/approval_widgets.dart';

/// Detail Pengajuan (desain "Tahap Berikutnya / Detail Persetujuan (Atasan)", APPR-03).
///
/// Menampilkan pengaju, rincian, alasan, lampiran, dampak ke sisa cuti,
/// ketersediaan tim, dan alur persetujuan. Atasan bisa menyetujui (catatan
/// opsional) atau menolak (pindah ke layar alasan penolakan).
class ApprovalDetailScreen extends ConsumerStatefulWidget {
  const ApprovalDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ApprovalDetailScreen> createState() =>
      _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends ConsumerState<ApprovalDetailScreen> {
  final _noteCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  /// Daftar dimuat ulang otomatis setelah berhasil (ApprovalActions.approve).
  Future<void> _approve() async {
    setState(() => _sending = true);
    final result = await ref
        .read(approvalActionsProvider)
        .approve(widget.id, note: _noteCtrl.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        showMessage(
          context,
          'Disetujui. Diteruskan ke Admin SDM untuk verifikasi.',
        );
        context.pop();
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  Future<void> _reject() async {
    // Layar penolakan mengembalikan true bila pengajuan berhasil ditolak.
    final rejected = await context.push<bool>('/approvals/${widget.id}/reject');
    if (rejected == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(approvalDetailProvider(widget.id));
    final pending = detail.value?.request.isPending ?? false;

    return SubPage(
      title: 'Detail Pengajuan',
      bottom: !pending
          ? null
          : Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'Tolak',
                    kind: ButtonKind.danger,
                    onPressed: _sending ? null : _reject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: 'Setujui Pengajuan',
                    loading: _sending,
                    onPressed: _approve,
                  ),
                ),
              ],
            ),
      body: AsyncView(
        value: detail,
        onRetry: () => ref.invalidate(approvalDetailProvider(widget.id)),
        builder: _content,
      ),
    );
  }

  Widget _content(ApprovalItem item) {
    final r = item.request;
    final me = ref.watch(currentUserProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pengaju
        AppCard(
          child: ApplicantRow(
            item: item,
            subtitle:
                '${item.employeePosition}\nNIK ${item.employeeNik} · ${item.subUnitName}',
            badge: StatusPill(r.statusLabel, tone: r.statusTone),
          ),
        ),
        const SizedBox(height: 12),

        // Rincian pengajuan
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                r.isLeave ? r.type : 'Izin ${r.type}',
                style: AppText.sectionTitle,
              ),
              const SizedBox(height: 8),
              InfoRow('Tanggal', r.periodLabel),
              InfoRow(
                'Durasi',
                r.allDay
                    ? '${r.durationDays} hari kerja'
                    : '${r.durationHours} jam',
              ),
              InfoRow(
                'Diajukan',
                '${Fmt.shortDayDate(r.submittedAt)} · ${Fmt.time(r.submittedAt)}',
              ),
              if (r.substituteName != null)
                InfoRow('Pengganti', r.substituteName!),
              if (r.phone != null)
                InfoRow('No. HP', r.phone!, valueColor: AppColors.primary),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alasan', style: AppText.caption),
                    const SizedBox(height: 2),
                    Text(r.reason, style: AppText.body),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              r.attachmentName == null
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderStrong),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Tidak ada lampiran', style: AppText.caption),
                    )
                  : AttachmentChip(
                      name: r.attachmentName!,
                      size: item.attachmentSize,
                    ),
              if (r.status == 'rejected' && r.rejectReason != null) ...[
                const SizedBox(height: 8),
                InfoRow(
                  'Alasan ditolak',
                  r.rejectReason!,
                  valueColor: AppColors.red,
                ),
              ],
            ],
          ),
        ),

        // Dampak ke sisa cuti
        if (item.balanceBefore != null && item.balanceAfter != null) ...[
          const SizedBox(height: 12),
          _balanceCard(item.balanceBefore!, item.balanceAfter!),
        ],

        // Ketersediaan tim
        if (item.teamDays.isNotEmpty) ...[
          const SizedBox(height: 12),
          _teamCard(item),
        ],

        // Alur persetujuan
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alur Persetujuan', style: AppText.cardTitle),
              const SizedBox(height: 12),
              FlowStep(
                number: 1,
                title: 'Anda · ${me.name}',
                subtitle: r.isPending
                    ? 'Menunggu keputusan Anda'
                    : 'Sudah diputuskan',
                active: r.isPending,
                activeColor: AppColors.orange,
                subtitleColor: r.isPending ? AppColors.orange : null,
              ),
              const SizedBox(height: 10),
              const FlowStep(
                number: 2,
                title: 'Admin SDM',
                subtitle: 'Verifikasi & pencatatan setelah Anda setujui',
              ),
            ],
          ),
        ),

        // Catatan untuk karyawan (opsional)
        if (r.isPending) ...[
          const SizedBox(height: 16),
          Text(
            'Catatan untuk karyawan (opsional)',
            style: AppText.custom(12, FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Contoh: Disetujui, pastikan serah terima pekerjaan.',
            ),
          ),
        ],
      ],
    );
  }

  Widget _balanceCard(int before, int after) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sisa cuti saat ini',
                style: AppText.custom(
                  11,
                  FontWeight.w400,
                  AppColors.primaryDark,
                ),
              ),
              Text(
                '$before hari',
                style: AppText.custom(
                  18,
                  FontWeight.w700,
                  AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.arrow_forward, color: AppColors.primaryDark),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Jika disetujui',
                style: AppText.custom(
                  11,
                  FontWeight.w400,
                  AppColors.primaryDark,
                ),
              ),
              Text(
                '$after hari',
                style: AppText.custom(
                  18,
                  FontWeight.w700,
                  AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _teamCard(ApprovalItem item) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ketersediaan Tim', style: AppText.cardTitle),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final d in item.teamDays)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: d.isTight
                        ? AppColors.orangeSoft
                        : AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${Fmt.weekdayShort(d.date)}, ${d.date.day}',
                        style: AppText.custom(
                          13,
                          FontWeight.w700,
                          d.isTight ? AppColors.orange : AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        '${d.present}/${d.total} hadir',
                        style: AppText.custom(
                          11,
                          FontWeight.w400,
                          d.isTight ? AppColors.orange : AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (item.teamNote != null) ...[
          const SizedBox(height: 10),
          Text(item.teamNote!, style: AppText.small),
        ],
      ],
    ),
  );
}
