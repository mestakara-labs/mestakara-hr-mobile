import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../../domain/usecases/record_overtime.dart';
import '../overtime_labels.dart';
import '../overtime_providers.dart';
import '../widgets/overtime_widgets.dart';

/// Form "Ajukan Lembur" (desain page 06, khusus Mandor / BRM-5 ke atas).
///
/// Alur: pilih karyawan (saya + bawahan) → tanggal & jam → keterangan →
/// kirim. Setelah jam dipilih, server menandai karyawan yang bentrok
/// ("Sudah diajukan"). Bila tetap bentrok saat dikirim, pop up "Data lembur
/// telah diajukan" menawarkan lanjut tanpa karyawan itu. Mengembalikan
/// true (lewat pop) bila terkirim.
class OvertimeRequestScreen extends ConsumerStatefulWidget {
  const OvertimeRequestScreen({super.key});

  @override
  ConsumerState<OvertimeRequestScreen> createState() =>
      _OvertimeRequestScreenState();
}

class _OvertimeRequestScreenState extends ConsumerState<OvertimeRequestScreen> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _start = const TimeOfDay(hour: 17, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 19, minute: 0);
  final _noteCtrl = TextEditingController();
  final _selected = <String>{};
  bool _initialized = false;
  bool _sending = false;
  String? _error;

  /// Data terakhir: tetap tampil saat daftar dimuat ulang untuk jam baru.
  OvertimeCandidates? _last;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  static String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  OvertimeCandidatesQuery get _query =>
      (date: _date, startTime: _hhmm(_start), endTime: _hhmm(_end));

  int get _minutes => overtimeMinutes(_hhmm(_start), _hhmm(_end));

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
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  /// Pilihan awal = saya sendiri; karyawan yang bentrok dilepas otomatis.
  void _sync(OvertimeCandidates c) {
    _last = c;
    if (!_initialized) {
      _initialized = true;
      for (final x in c.items) {
        if (x.isSelf && x.conflict == null) _selected.add(x.employeeId);
      }
    }
    _selected.removeWhere(
      (id) => c.items.any((x) => x.employeeId == id && x.conflict != null),
    );
  }

  Future<void> _submit({Set<String>? exclude}) async {
    final ids = _selected.where((id) => !(exclude?.contains(id) ?? false));
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref.read(overtimeActionsProvider).submit(
      OvertimeSubmission(
        employeeIds: ids.toList(),
        date: _date,
        startTime: _hhmm(_start),
        endTime: _hhmm(_end),
        description: _noteCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok(value: OvertimeSubmitted()):
        context.pop(true);
      case Ok(value: OvertimeConflicted(:final conflicts)):
        await _showConflicts(conflicts);
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  /// Pop up bentrok: lanjut tanpa karyawan itu, atau lihat pengajuan lain.
  Future<void> _showConflicts(List<OvertimeConflict> conflicts) async {
    final ids = {for (final c in conflicts) c.employeeId};
    final remaining = _selected.difference(ids);
    final first = conflicts.first;
    final submitted = first.isAlreadySubmitted;
    final names = conflicts.map((c) => c.employeeName).join(', ');
    final by = first.submittedBy;

    final choice = await showAppDialog<String>(
      context,
      dismissible: false,
      builder: (ctx) => AppDialog(
        icon: Icons.priority_high,
        tone: DialogTone.warning,
        title: submitted
            ? 'Data lembur telah diajukan'
            : 'Lembur tidak bisa diajukan',
        message: [for (final c in conflicts) c.message].join('\n'),
        content: submitted && conflicts.length == 1
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InfoRow('Karyawan', first.employeeName),
                  if (first.date != null)
                    InfoRow(
                      'Tanggal & jam',
                      '${Fmt.shortDayDate(first.date!)} · '
                          '${otTime(first.startTime)} – ${otTime(first.endTime)}',
                    ),
                  if (by != null)
                    InfoRow(
                      'Diajukan oleh',
                      [
                        by.name,
                        if (by.positionTitle?.isNotEmpty ?? false)
                          by.positionTitle!,
                      ].join(' · '),
                    ),
                  if (first.status != null)
                    InfoRow('Status', otStatus(first.status!).$1),
                ],
              )
            : null,
        actions: [
          if (remaining.isNotEmpty)
            DialogAction(
              conflicts.length == 1
                  ? 'Lanjutkan tanpa ${first.employeeName}'
                  : 'Lanjutkan tanpa ${conflicts.length} karyawan',
              onPressed: () => Navigator.pop(ctx, 'continue'),
            ),
          if (submitted && first.batchId != null && by != null)
            DialogAction(
              'Lihat Pengajuan ${by.name}',
              kind: DialogButtonKind.outline,
              onPressed: () => Navigator.pop(ctx, 'view'),
            ),
          DialogAction(
            remaining.isEmpty ? 'Tutup' : 'Batal',
            kind: DialogButtonKind.outline,
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'continue':
        setState(() => _selected.removeAll(ids));
        await _submit();
      case 'view':
        context.push('/overtime/batch/${first.batchId}');
      default:
        if (remaining.isEmpty) {
          setState(() => _error = 'Tidak ada karyawan yang bisa diajukan: $names.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(overtimeCandidatesProvider(_query));
    final data = value.value ?? _last;
    if (value.value != null) _sync(value.value!);

    return SubPage(
      title: 'Ajukan Lembur',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Kirim Pengajuan Lembur',
            icon: Icons.send_outlined,
            loading: _sending,
            onPressed: data == null || _selected.isEmpty ? null : _submit,
          ),
          const SizedBox(height: 8),
          Text(
            'Status pengajuan dapat dipantau di menu Lembur.',
            style: AppText.caption,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InfoBanner(
            'Pengajuan lembur khusus jabatan Mandor / BRM-5 ke atas — '
            'berlaku untuk karyawan Tetap, PKWT, maupun Casual.',
          ),
          _label('Diajukan untuk *'),
          if (data == null)
            AsyncView(
              value: value,
              onRetry: () => ref.invalidate(overtimeCandidatesProvider(_query)),
              builder: (_) => const SizedBox.shrink(),
            )
          else
            _candidates(data.items),
          const SizedBox(height: 6),
          Text(
            '${_selected.length} orang dipilih · Hanya Anda dan bawahan Anda '
            'yang dapat dipilih. Lembur untuk atasan tidak dapat diajukan.',
            style: AppText.caption,
          ),
          _label('Tanggal *'),
          _pickerBox(
            Fmt.shortDayDate(_date),
            Icons.calendar_today_outlined,
            _pickDate,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Jam Mulai *'),
                    _pickerBox(
                      otTime(_hhmm(_start)),
                      Icons.schedule,
                      () => _pickTime(true),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Jam Selesai *'),
                    _pickerBox(
                      otTime(_hhmm(_end)),
                      Icons.schedule,
                      () => _pickTime(false),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('Durasi lembur per orang', style: AppText.small),
                ),
                Text(
                  _minutes > 0 ? otHours(_minutes / 60) : '-',
                  style: AppText.custom(14, FontWeight.w700),
                ),
              ],
            ),
          ),
          _label('Keterangan *'),
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'Pekerjaan yang dilakukan saat lembur',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: AppText.custom(12, FontWeight.w600, AppColors.red),
            ),
          ],
          if (data != null && data.approvalFlow.isNotEmpty) ...[
            const SizedBox(height: 12),
            OvertimeFlowCard(steps: data.approvalFlow),
          ],
        ],
      ),
    );
  }

  Widget _candidates(List<OvertimeCandidate> items) {
    if (items.isEmpty) return const EmptyView('Tidak ada karyawan.');
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final c in items) _candidateRow(c),
        ],
      ),
    );
  }

  Widget _candidateRow(OvertimeCandidate c) {
    final enabled = c.conflict == null;
    final checked = _selected.contains(c.employeeId);
    void toggle() => setState(
      () => checked ? _selected.remove(c.employeeId) : _selected.add(c.employeeId),
    );
    final subtitle = [
      c.positionTitle,
      if (c.isSelf && c.brmLevel != null) 'BRM-${c.brmLevel}' else c.workGroupName,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    final badge = _badge(c);

    return InkWell(
      onTap: enabled ? toggle : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              InitialsAvatar(c.initials, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.isSelf ? 'Saya sendiri' : c.name,
                      style: AppText.custom(14, FontWeight.w600),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: AppText.caption),
                  ],
                ),
              ),
              ?badge,
              Checkbox(
                value: checked,
                onChanged: enabled ? (_) => toggle() : null,
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _badge(OvertimeCandidate c) {
    final conflict = c.conflict;
    if (conflict != null) {
      return StatusPill(
        conflict.isAlreadySubmitted ? 'Sudah diajukan' : 'Tidak bisa',
        tone: Tone.red,
      );
    }
    final status = c.employmentStatus;
    if (status == null || status.isEmpty) return null;
    return StatusPill(status, tone: Tone.neutral);
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: AppText.custom(12, FontWeight.w600)),
  );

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
            Expanded(
              child: Text(text, style: AppText.custom(14, FontWeight.w500)),
            ),
            Icon(icon, size: 18, color: AppColors.textSubtle),
          ],
        ),
      ),
    );
  }
}
