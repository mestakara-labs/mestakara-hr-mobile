import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/labels/leave_request_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/approval_entities.dart';
import '../approval_labels.dart';

/// Widget kecil yang dipakai bersama layar daftar & detail persetujuan.

/// "3 jam lalu", "1 hari lalu".
String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 60) return '${d.inMinutes.clamp(1, 59)} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

/// Baris pengaju: avatar, nama, jabatan, dan badge di kanan.
class ApplicantRow extends StatelessWidget {
  const ApplicantRow({
    super.key,
    required this.item,
    required this.subtitle,
    required this.badge,
  });

  final ApprovalItem item;
  final String subtitle;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InitialsAvatar(
          item.initials,
          tone: item.request.isLeave ? Tone.green : Tone.orange,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.employeeName,
                style: AppText.custom(15, FontWeight.w700),
              ),
              Text(subtitle, style: AppText.caption),
            ],
          ),
        ),
        badge,
      ],
    );
  }
}

/// Kotak abu berisi jenis, periode, dan alasan pengajuan.
class RequestSummaryBox extends StatelessWidget {
  const RequestSummaryBox({super.key, required this.item});

  final ApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final r = item.request;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.title, style: AppText.bodyStrong),
          const SizedBox(height: 2),
          Text(r.periodLabel, style: AppText.small),
          if (r.reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '“${r.reason}”',
              style: AppText.custom(12, FontWeight.w400, AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lampiran berupa pil biru, mis. "surat-dokter.pdf · 240 KB".
class AttachmentChip extends StatelessWidget {
  const AttachmentChip({super.key, required this.name, this.size});

  final String name;
  final String? size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.attach_file, size: 16, color: AppColors.blue),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              size == null ? name : '$name · $size',
              style: AppText.custom(12, FontWeight.w500, AppColors.blue),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
