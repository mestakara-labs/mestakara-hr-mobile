import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../overtime_labels.dart';
import '../overtime_providers.dart';

/// Detail satu kiriman lembur (GET /mobile/overtimes/batches/{id}).
///
/// Pengaju & atasannya melihat semua karyawan; karyawan di dalamnya hanya
/// melihat barisnya sendiri. Per karyawan ditampilkan status, jam yang
/// DISETUJUI (bisa berbeda dari yang diajukan bila disesuaikan Superadmin),
/// alasan penyesuaian/penolakan, dan catatan untuk karyawan.
class OvertimeBatchScreen extends ConsumerWidget {
  const OvertimeBatchScreen({super.key, required this.batchId});

  final String batchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SubPage(
      title: 'Detail Lembur',
      body: AsyncView(
        value: ref.watch(overtimeBatchProvider(batchId)),
        onRetry: () => ref.invalidate(overtimeBatchProvider(batchId)),
        builder: (b) => _content(b),
      ),
    );
  }

  Widget _content(OvertimeBatch b) {
    final (statusText, statusTone) = otStatus(b.status, stage: b.stage);
    final by = b.submittedBy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Pengajuan Lembur', style: AppText.sectionTitle),
                  ),
                  StatusPill(statusText, tone: statusTone),
                ],
              ),
              const SizedBox(height: 8),
              if (by != null)
                InfoRow(
                  'Diajukan oleh',
                  [
                    by.name,
                    if (by.positionTitle?.isNotEmpty ?? false) by.positionTitle!,
                  ].join(' · '),
                ),
              InfoRow('Tanggal', Fmt.shortDayDate(b.date)),
              InfoRow('Jam diajukan', b.timeRange),
              InfoRow('Durasi per orang', b.hoursLabel),
              InfoRow('Jenis', b.type),
              InfoRow('Untuk', b.forLabel),
              if (b.submittedAt != null)
                InfoRow(
                  'Dikirim',
                  '${Fmt.shortDayDate(b.submittedAt!)} · ${Fmt.time(b.submittedAt)}',
                ),
              const SizedBox(height: 8),
              _box('Keterangan', b.description),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alur Persetujuan', style: AppText.cardTitle),
              const SizedBox(height: 12),
              FlowStep(
                number: 1,
                title: b.supervisor?.name ?? 'Atasan pengaju',
                subtitle: switch (b.supervisor?.decision) {
                  'approve' => 'Disetujui atasan'
                      '${b.supervisor?.decidedAt == null ? '' : ' · ${Fmt.shortDayDate(b.supervisor!.decidedAt!)}'}',
                  'reject' => 'Ditolak atasan',
                  _ => 'Menunggu persetujuan atasan',
                },
                active: b.stage == 'pending_supervisor',
                activeColor: AppColors.orange,
              ),
              const SizedBox(height: 10),
              FlowStep(
                number: 2,
                title: 'Superadmin SDM',
                subtitle: 'Persetujuan akhir · per karyawan',
                active: b.stage == 'pending_hr',
                activeColor: AppColors.orange,
              ),
            ],
          ),
        ),
        SectionHeader('Karyawan (${b.employees.length})'),
        for (final r in b.employees)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RowCard(row: r),
          ),
      ],
    );
  }

  static Widget _box(String label, String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 2),
        Text(text, style: AppText.body),
      ],
    ),
  );
}

/// Satu karyawan dalam kiriman.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.row});

  final OvertimeRow row;

  @override
  Widget build(BuildContext context) {
    final r = row;
    final (statusText, statusTone) = otStatus(r.status, stage: r.stage);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(r.initials, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.isSelf ? '${r.name} (Anda)' : r.name,
                      style: AppText.custom(14, FontWeight.w700),
                    ),
                    if (r.positionTitle?.isNotEmpty ?? false)
                      Text(r.positionTitle!, style: AppText.caption),
                  ],
                ),
              ),
              StatusPill(statusText, tone: statusTone),
            ],
          ),
          const SizedBox(height: 8),
          if (r.isApproved) ...[
            InfoRow('Jam disetujui', r.timeRange),
            InfoRow('Durasi disetujui', r.hoursLabel),
            if (r.isAdjusted)
              InfoRow(
                'Semula diajukan',
                '${otTime(r.startTime)} – ${otTime(r.endTime)} · ${otHours(r.hours)}',
              ),
          ] else
            InfoRow('Jam diajukan', '${r.timeRange} · ${r.hoursLabel}'),
          if (r.number != null) InfoRow('No. dokumen', r.number!),
          if (r.isAdjusted && r.approvedDescription != null)
            _note('Uraian disetujui', r.approvedDescription!),
          if (r.isAdjusted && r.adjustmentReason != null)
            _note('Alasan penyesuaian', r.adjustmentReason!),
          if (r.isRejected && r.rejectReason != null)
            _note('Alasan ditolak', r.rejectReason!, color: AppColors.red),
          if (r.noteForEmployee?.isNotEmpty ?? false)
            _note('Catatan untuk karyawan', r.noteForEmployee!),
        ],
      ),
    );
  }

  Widget _note(String label, String text, {Color? color}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 2),
        Text(text, style: AppText.custom(13, FontWeight.w500, color)),
      ],
    ),
  );
}
