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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Setujui pengajuan?'),
        content: Text(
          '${item.employeeName}\n${item.request.title}\n${item.request.periodLabel}',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => ctx.pop(true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    // Daftar dimuat ulang otomatis setelah berhasil (ApprovalActions.approve).
    final result = await ref.read(approvalActionsProvider).approve(item.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        showMessage(
          context,
          'Disetujui. Diteruskan ke Admin SDM untuk verifikasi.',
        );
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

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
            for (final item in data.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ApprovalCard(
                  item: item,
                  onTap: () => _open('/approvals/${item.id}'),
                  onReject: () => _open('/approvals/${item.id}/reject'),
                  onApprove: () => _approve(item),
                ),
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
                      'pengajuan · ${s.pendingLeave} cuti, ${s.pendingPermit} izin',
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
                  mini('${s.teamOnLeaveToday} orang', 'Tim cuti hari ini'),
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
                    tone: r.isLeave ? Tone.blue : Tone.orange,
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
