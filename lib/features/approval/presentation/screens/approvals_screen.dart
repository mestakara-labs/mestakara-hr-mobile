import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../shared/labels/leave_request_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/approval_entities.dart';
import '../approval_labels.dart';
import '../approval_providers.dart';
import '../widgets/approval_widgets.dart';

/// Persetujuan Tim (desain "Tahap Berikutnya / Persetujuan Tim (Atasan)", APPR-01).
///
/// Alur: ringkasan → filter status → kartu pengajuan.
///  - Ketuk kartu → detail (/approvals/{id}).
///  - "Setujui" → konfirmasi → keputusan dikirim.
///  - "Tolak" → layar alasan penolakan (/approvals/{id}/reject).
///  - Lembur: kartu dikelompokkan per kiriman; "Setujui semua (n)"
///    menyetujui seluruh karyawan kiriman itu sekaligus (decide-bulk).
class ApprovalsScreen extends ConsumerStatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  ConsumerState<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends ConsumerState<ApprovalsScreen> {
  /// Filter status: pending | approved | rejected | all.
  String _status = 'pending';

  void _reload() => ref.invalidate(approvalsProvider);

  /// Buka layar lain lalu muat ulang daftar setelah kembali.
  Future<void> _open(String route) async {
    await context.push(route);
    _reload();
  }

  Future<void> _approve(ApprovalItem item) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.task_alt_rounded,
      tone: DialogTone.success,
      title: 'Setujui pengajuan?',
      message: '${item.employeeName}\n${item.request.title}\n${item.request.periodLabel}',
      confirmLabel: 'Setujui',
    );
    if (!ok) return;
    // Daftar dimuat ulang otomatis setelah berhasil (ApprovalActions.approve).
    final result = await ref.read(approvalActionsProvider).approve(item.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        showMessage(
          context,
          'Disetujui. Diteruskan ke Superadmin untuk persetujuan akhir.',
        );
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  Future<void> _approveBatch(List<ApprovalItem> items) async {
    final ot = items.first.overtime!;
    final ok = await showConfirmDialog(
      context,
      icon: Icons.task_alt_rounded,
      tone: DialogTone.success,
      title: 'Setujui semua lembur kiriman ini?',
      message:
          'Diajukan ${ot.submittedByName}\n'
          '${items.map((i) => i.employeeName).join(', ')}',
      confirmLabel: 'Setujui ${items.length} karyawan',
    );
    if (!ok) return;
    final result = await ref
        .read(approvalActionsProvider)
        .approveAll([for (final i in items) i.id]);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value) when value.failed.isEmpty:
        showMessage(
          context,
          '${value.decided.length} lembur disetujui. Diteruskan ke Superadmin.',
        );
      case Ok(:final value):
        showMessage(
          context,
          '${value.decided.length} disetujui, ${value.failed.length} gagal: '
          '${value.failed.first}',
          error: true,
        );
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  /// Item lembur menunggu yang satu kiriman dikumpulkan; yang lain tetap.
  List<Object> _grouped(List<ApprovalItem> items) {
    final out = <Object>[];
    final batches = <String, List<ApprovalItem>>{};
    for (final i in items) {
      final ot = i.overtime;
      if (ot == null || !i.request.isPending) {
        out.add(i);
        continue;
      }
      final group = batches[ot.batchId];
      if (group == null) {
        final list = [i];
        batches[ot.batchId] = list;
        out.add(list);
      } else {
        group.add(i);
      }
    }
    // Kiriman berisi satu karyawan tampil sebagai kartu biasa.
    return [for (final o in out) (o is List<ApprovalItem> && o.length == 1) ? o.first : o];
  }

  Widget _card(ApprovalItem item) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: _ApprovalCard(
      item: item,
      onTap: () => _open('/approvals/${item.id}'),
      onReject: () => _open('/approvals/${item.id}/reject'),
      onApprove: () => _approve(item),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(approvalsProvider(_status));

    return SubPage(
      title: 'Persetujuan Tim',
      body: AsyncView(
        value: list,
        onRetry: _reload,
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryCard(data.summary),
            const SectionHeader('Pengajuan Tim'),
            FilterPills<String>(
              options: {
                'pending': 'Menunggu · ${data.summary.pending}',
                'approved': 'Disetujui',
                'rejected': 'Ditolak',
                'all': 'Semua',
              },
              selected: _status,
              onSelected: (v) => setState(() => _status = v),
            ),
            const SizedBox(height: 12),
            if (data.items.isEmpty) const EmptyView('Tidak ada pengajuan.'),
            for (final entry in _grouped(data.items))
              if (entry is ApprovalItem)
                _card(entry)
              else if (entry is List<ApprovalItem>)
                _BatchGroup(
                  items: entry,
                  onApproveAll: () => _approveBatch(entry),
                  cardBuilder: _card,
                ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(ApprovalSummary s) {
    Widget mini(String value, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: AppText.custom(14, FontWeight.w700, Colors.white),
            ),
            Text(
              label,
              style: AppText.custom(11, FontWeight.w400, Colors.white70),
            ),
          ],
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: GreenHeader(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Menunggu Persetujuan Anda',
                style: AppText.custom(12, FontWeight.w500, Colors.white70),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${s.pending}',
                    style: AppText.display(34, Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'pengajuan · ${s.breakdown}',
                      style: AppText.custom(
                        13,
                        FontWeight.w500,
                        Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  mini('${s.approvedThisMonth}', 'Disetujui bln ini'),
                  const SizedBox(width: 8),
                  mini('${s.rejectedThisMonth}', 'Ditolak bln ini'),
                  const SizedBox(width: 8),
                  mini('${s.teamOnLeaveToday} orang', 'Tim izin hari ini'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu satu pengajuan dengan tombol Tolak / Setujui.
class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    required this.item,
    required this.onTap,
    required this.onReject,
    required this.onApprove,
  });

  final ApprovalItem item;
  final VoidCallback onTap;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final r = item.request;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ApplicantRow(
            item: item,
            subtitle: '${item.employeePosition} · ${timeAgo(r.submittedAt)}',
            badge: r.isPending
                ? StatusPill(
                    item.kindLabel,
                    tone: r.kindTone,
                  )
                : StatusPill(r.statusLabel, tone: r.statusTone),
          ),
          const SizedBox(height: 12),
          RequestSummaryBox(item: item),
          if (item.teamWarning != null) ...[
            const SizedBox(height: 8),
            InfoBanner(
              item.teamWarning!,
              icon: Icons.warning_amber_rounded,
              color: AppColors.orange,
              background: AppColors.orangeSoft,
            ),
          ],
          if (r.attachmentName != null) ...[
            const SizedBox(height: 8),
            AttachmentChip(name: r.attachmentName!, size: item.attachmentSize),
          ],
          if (r.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Tolak',
                    kind: ButtonKind.danger,
                    height: 44,
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Setujui',
                    height: 44,
                    onPressed: onApprove,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kelompok lembur satu kiriman: judul + "Setujui semua (n)" + kartu tiap
/// karyawan (tetap bisa diputuskan satu per satu).
class _BatchGroup extends StatelessWidget {
  const _BatchGroup({
    required this.items,
    required this.onApproveAll,
    required this.cardBuilder,
  });

  final List<ApprovalItem> items;
  final VoidCallback onApproveAll;
  final Widget Function(ApprovalItem) cardBuilder;

  @override
  Widget build(BuildContext context) {
    final ot = items.first.overtime!;
    final r = items.first.request;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kiriman lembur ${ot.submittedByName}',
            style: AppText.custom(14, FontWeight.w700),
          ),
          Text(
            '${r.periodLabel} · ${items.length} dari ${ot.batchSize} karyawan menunggu',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Setujui semua (${items.length})',
            icon: Icons.done_all,
            height: 44,
            onPressed: onApproveAll,
          ),
          const SizedBox(height: 12),
          for (final i in items) cardBuilder(i),
        ],
      ),
    );
  }
}
