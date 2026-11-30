import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/admin_entities.dart';
import '../../domain/admin_repository.dart';
import '../admin_providers.dart';

/// Pemilih bulan: ‹ Oktober 2026 ›.
class MonthPickerBar extends StatelessWidget {
  const MonthPickerBar({
    super.key,
    required this.month,
    required this.onChanged,
    this.trailing,
  });

  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => onChanged(DateTime(month.year, month.month - 1, 1)),
          ),
          Expanded(
            child: Text(
              Fmt.monthYear(month),
              textAlign: TextAlign.center,
              style: AppText.custom(15, FontWeight.w700),
            ),
          ),
          ?trailing,
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => onChanged(DateTime(month.year, month.month + 1, 1)),
          ),
        ],
      ),
    );
  }
}

/// Tombol unduh rekap: simpan ke HP lalu buka dengan aplikasi bawaan.
class DownloadButton extends ConsumerStatefulWidget {
  const DownloadButton({super.key, required this.label, required this.what});

  final String label;
  final AdminDownload what;

  @override
  ConsumerState<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends ConsumerState<DownloadButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    final result = await ref.read(adminActionsProvider).download(widget.what);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        final open = await OpenFilex.open(value.path);
        if (!mounted) return;
        showMessage(
          context,
          open.type == ResultType.done
              ? 'Tersimpan: ${value.name}'
              : 'Tersimpan: ${value.name}. Tidak ada aplikasi untuk membukanya.',
          type: open.type == ResultType.done ? ToastType.success : ToastType.info,
        );
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => AppButton(
    label: widget.label,
    icon: Icons.download_outlined,
    loading: _busy,
    onPressed: _run,
  );
}

/// Dialog alasan penolakan: pilihan kode + teks wajib. null = batal.
Future<RejectInput?> showRejectDialog(
  BuildContext context, {
  required String title,
  required Map<String, String> codes,
}) {
  return showModalBottomSheet<RejectInput>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _RejectSheet(title: title, codes: codes),
  );
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet({required this.title, required this.codes});

  final String title;
  final Map<String, String> codes;

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  late String _code = widget.codes.keys.first;
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Alasan penolakan wajib diisi.');
      return;
    }
    Navigator.pop(context, RejectInput(code: _code, reason: text));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppText.sectionTitle),
            const SizedBox(height: 12),
            Text('Alasan penolakan *', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in widget.codes.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _code == e.key,
                    onSelected: (_) => setState(() => _code = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(hintText: 'Tulis alasan untuk karyawan'),
            ),
            if (_error != null)
              Text(_error!, style: AppText.custom(12, FontWeight.w600, AppColors.red)),
            const SizedBox(height: 8),
            AppButton(label: 'Tolak', kind: ButtonKind.danger, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// Kode alasan tolak izin (leave-requests/reject).
const leaveRejectCodes = {
  'team_short': 'Tim kurang orang',
  'attachment_invalid': 'Lampiran tidak sah',
  'too_late': 'Terlambat diajukan',
  'other': 'Lainnya',
};

/// Kode alasan tolak lembur (overtime-requests/reject).
const overtimeRejectCodes = {
  'not_needed': 'Tidak diperlukan',
  'no_clock_out': 'Tidak absen pulang',
  'too_late': 'Terlambat diajukan',
  'other': 'Lainnya',
};

/// Admin Sub Unit yang daftar karyawan dikelolanya belum diisi Superadmin
/// di web (akun lama tidak diisi otomatis).
const noManagedEmployeesText =
    'Belum ada karyawan yang dikelola. Minta Superadmin mengisi daftar '
    'karyawan yang Anda kelola di web.';

/// Pesan ringkas hasil keputusan sekaligus.
String bulkMessage(String verb, AdminBulkResult r) => r.failed.isEmpty
    ? '${r.done} pengajuan $verb.'
    : '${r.done} $verb, ${r.failed.length} gagal: ${r.failed.first}';

/// "2 jam" / "1,5 jam" dari menit.
String minutesLabel(int minutes) {
  final h = minutes / 60;
  final text = h % 1 == 0 ? h.toInt().toString() : h.toStringAsFixed(1).replaceAll('.', ',');
  return '$text jam';
}

/// "16:00" → "16.00"; kosong → "--.--".
String hm(String? t) => (t == null || t.isEmpty) ? '--.--' : t.replaceAll(':', '.');
