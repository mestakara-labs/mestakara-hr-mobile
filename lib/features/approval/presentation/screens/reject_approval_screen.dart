import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../shared/labels/leave_request_labels.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/approval_entities.dart';
import '../approval_providers.dart';

/// Tolak Pengajuan (desain "Tahap Berikutnya / Tolak Pengajuan (Atasan)", APPR-04).
///
/// Alasan penolakan wajib: pilih salah satu pilihan cepat dan/atau tulis
/// teks. Catatan untuk karyawan opsional. Setelah berhasil, layar ditutup
/// dengan hasil `true` agar layar detail ikut ditutup.
class RejectApprovalScreen extends ConsumerStatefulWidget {
  const RejectApprovalScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<RejectApprovalScreen> createState() =>
      _RejectApprovalScreenState();
}

class _RejectApprovalScreenState extends ConsumerState<RejectApprovalScreen> {
  String? _quickReason;
  final _reasonCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  /// Gabungan pilihan cepat + teks, mis. "Bentrok jadwal tim: Tanggal 12 ...".
  String get _reason => [
    if (_quickReason != null) _quickReason!,
    if (_reasonCtrl.text.trim().isNotEmpty) _reasonCtrl.text.trim(),
  ].join(': ');

  /// Alasan wajib diperiksa oleh use case RejectApproval (APPR-04); daftar &
  /// detail dimuat ulang otomatis setelah berhasil (ApprovalActions.reject).
  Future<void> _submit() async {
    setState(() => _sending = true);
    final result = await ref
        .read(approvalActionsProvider)
        .reject(widget.id, reason: _reason, note: _noteCtrl.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        showMessage(context, 'Pengajuan ditolak.');
        context.pop(true);
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(approvalDetailProvider(widget.id)).value;

    return SubPage(
      title: 'Tolak Pengajuan',
      bottom: Row(
        children: [
          Expanded(
            flex: 2,
            child: AppButton(
              label: 'Batal',
              kind: ButtonKind.outline,
              onPressed: () => context.pop(false),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: _RedButton(
              label: 'Tolak Pengajuan',
              loading: _sending,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            detail == null
                ? 'Tolak pengajuan?'
                : 'Tolak pengajuan ${detail.request.isLeave ? 'cuti' : 'izin'}?',
            style: AppText.custom(20, FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (detail != null)
            Text(
              '${detail.employeeName} · ${detail.request.title} · ${detail.request.periodLabel}. '
              'Alasan penolakan akan dikirim ke karyawan.',
              style: AppText.small,
            ),
          const SizedBox(height: 20),
          Text(
            'Alasan penolakan *',
            style: AppText.custom(12, FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reason in rejectReasons)
                ChoiceChip(
                  label: Text(reason),
                  selected: reason == _quickReason,
                  showCheckmark: false,
                  selectedColor: AppColors.redSoft,
                  backgroundColor: AppColors.surface,
                  labelStyle: AppText.custom(
                    12,
                    FontWeight.w600,
                    reason == _quickReason
                        ? AppColors.red
                        : AppColors.textMuted,
                  ),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: reason == _quickReason
                          ? AppColors.red
                          : AppColors.borderStrong,
                    ),
                  ),
                  onSelected: (sel) =>
                      setState(() => _quickReason = sel ? reason : null),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Jelaskan alasan penolakan',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Catatan untuk karyawan (opsional)',
            style: AppText.custom(12, FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Mis. silakan ajukan ulang untuk tanggal lain',
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol merah penuh (khusus aksi menolak).
class _RedButton extends StatelessWidget {
  const _RedButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.red,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: AppText.custom(16, FontWeight.w700),
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(label),
    ),
  );
}
