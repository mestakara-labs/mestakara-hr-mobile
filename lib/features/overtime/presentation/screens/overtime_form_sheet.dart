import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../overtime_providers.dart';

/// Buka form "Catat Lembur" (OT-03). Mengembalikan true bila tersimpan.
Future<bool?> showOvertimeForm(BuildContext context, {required String rulesNote}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _OvertimeForm(rulesNote: rulesNote),
  );
}

class _OvertimeForm extends ConsumerStatefulWidget {
  const _OvertimeForm({required this.rulesNote});

  final String rulesNote;

  @override
  ConsumerState<_OvertimeForm> createState() => _OvertimeFormState();
}

class _OvertimeFormState extends ConsumerState<_OvertimeForm> {
  DateTime _date = DateTime.now();
  TimeOfDay _start = const TimeOfDay(hour: 16, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 18, minute: 0);
  final _noteCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  /// "16:00" — format jam untuk API.
  String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now.subtract(const Duration(days: 31)),
      lastDate: now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(context: context, initialTime: isStart ? _start : _end);
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  /// Validasi isian ada di RecordOvertime; pesannya tampil di bawah form.
  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref.read(overtimeActionsProvider).record(
      OvertimeSubmission(
        date: _date,
        startTime: _hhmm(_start),
        endTime: _hhmm(_end),
        description: _noteCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catat Lembur', style: AppText.sectionTitle),
            const SizedBox(height: 4),
            Text('Pengajuan dikirim ke atasan untuk disetujui.', style: AppText.small),
            const SizedBox(height: 16),
            Text('Tanggal', style: AppText.label),
            const SizedBox(height: 6),
            _pickerBox(Fmt.dayDate(_date), Icons.calendar_today_outlined, _pickDate),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jam mulai', style: AppText.label),
                      const SizedBox(height: 6),
                      _pickerBox(_hhmm(_start).replaceAll(':', '.'), Icons.schedule, () => _pickTime(true)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jam selesai', style: AppText.label),
                      const SizedBox(height: 6),
                      _pickerBox(_hhmm(_end).replaceAll(':', '.'), Icons.schedule, () => _pickTime(false)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Keterangan *', style: AppText.label),
            const SizedBox(height: 6),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              maxLength: 255,
              decoration: const InputDecoration(hintText: 'Pekerjaan yang dilakukan saat lembur'),
            ),
            if (widget.rulesNote.isNotEmpty) Text(widget.rulesNote, style: AppText.caption),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: AppText.custom(12, FontWeight.w600, AppColors.red)),
            ],
            const SizedBox(height: 16),
            AppButton(label: 'Kirim Pengajuan', loading: _saving, onPressed: _submit),
          ],
        ),
      ),
    );
  }

  Widget _pickerBox(String text, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.borderStrong),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(child: Text(text, style: AppText.custom(14, FontWeight.w500))),
            Icon(icon, size: 18, color: AppColors.textSubtle),
          ],
        ),
      ),
    );
  }
}
