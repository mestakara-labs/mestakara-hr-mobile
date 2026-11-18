import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../app/providers.dart';
import '../../domain/leave_entities.dart';
import '../../domain/usecases/submit_leave_request.dart';
import '../leave_providers.dart';
import '../widgets/leave_widgets.dart';

/// Form Pengajuan Izin (desain "Tahap Berikutnya / Pengajuan Izin", LEAVE-03).
///
/// Alur: pilih jenis izin → tanggal (atau jam, untuk jenis per jam) →
/// keterangan → lampiran → Kirim.
///
/// Daftar jenis, satuan (hari / hari kerja / jam), dan aturan lampiran
/// datang dari server (GET /mobile/leave-types), bukan pilihan tetap.
class PermitRequestScreen extends ConsumerStatefulWidget {
  const PermitRequestScreen({super.key});

  @override
  ConsumerState<PermitRequestScreen> createState() =>
      _PermitRequestScreenState();
}

class _PermitRequestScreenState extends ConsumerState<PermitRequestScreen> {
  String? _typeId; // null = jenis pertama dari server
  DateTime _start = _today();
  DateTime _end = _today();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  final _reasonCtrl = TextEditingController();
  PlatformFile? _attachment;
  bool _sending = false;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  /// Jenis izin aktif dari server (grup 'permit').
  List<LeaveType> _types() => (ref.watch(leaveTypesProvider).value ?? [])
      .where((t) => !t.isLeave)
      .toList();

  LeaveType? _selected(List<LeaveType> types) => types.isEmpty
      ? null
      : types.firstWhere((t) => t.id == _typeId, orElse: () => types.first);

  int _hours() => permitHours(hhmm(_startTime), hhmm(_endTime));

  Future<void> _submit(LeaveType type) async {
    setState(() => _sending = true);
    final result = await ref.read(leaveActionsProvider).submit(
      LeaveSubmission(
        leaveType: type,
        startDate: _start,
        endDate: type.isHourly ? _start : _end,
        startTime: type.isHourly ? hhmm(_startTime) : null,
        endTime: type.isHourly ? hhmm(_endTime) : null,
        reason: _reasonCtrl.text.trim(),
        attachmentBytes: await _attachment?.readAsBytes(),
        attachmentName: _attachment?.name,
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        showMessage(context, 'Pengajuan izin terkirim ke atasan.');
        context.pop();
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final typesValue = ref.watch(leaveTypesProvider);
    final type = _selected(_types());

    return SubPage(
      title: 'Pengajuan Izin',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Kirim Pengajuan Izin',
            icon: Icons.send_outlined,
            loading: _sending,
            onPressed: type == null ? null : () => _submit(type),
          ),
          const SizedBox(height: 8),
          Text(
            'Status pengajuan dapat dipantau di menu Izin & Cuti.',
            style: AppText.caption,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LeaveKindToggle(isLeave: false),
          const SizedBox(height: 16),
          AsyncView(
            value: typesValue,
            onRetry: () => ref.invalidate(leaveTypesProvider),
            builder: (_) => type == null
                ? const EmptyView(
                    'Belum ada jenis izin yang aktif. Hubungi Admin SDM.',
                  )
                : _form(type),
          ),
          const SizedBox(height: 16),
          ApprovalFlowCard(supervisorName: user.supervisorName),
        ],
      ),
    );
  }

  Widget _form(LeaveType type) {
    final days = leaveDays(type, _start, _end);
    final hint = type.attachmentHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hint != null) ...[InfoBanner(hint), const SizedBox(height: 16)],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Jenis Izin *'),
              _typeChips(type),
              _dateRow(type),
              if (type.isHourly) ...[
                const SizedBox(height: 4),
                TimeRangeRow(
                  start: _startTime,
                  end: _endTime,
                  onStartChanged: (t) => setState(() => _startTime = t),
                  onEndChanged: (t) => setState(() => _endTime = t),
                ),
              ],
              DurationBox(
                label: 'Durasi izin',
                value: type.isHourly ? '${_hours()} jam' : '$days hari',
              ),
              const FieldLabel('Keterangan *'),
              TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Tulis keterangan izin',
                ),
              ),
              LeaveAttachmentField(
                allowed: type.allowsAttachment,
                required: type.attachmentRequired(days),
                file: _attachment,
                onChanged: (f) => setState(() => _attachment = f),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _typeChips(LeaveType selected) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final t in _types())
        ChoiceChip(
          label: Text(t.name),
          selected: t.id == selected.id,
          showCheckmark: true,
          checkmarkColor: Colors.white,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          labelStyle: AppText.custom(
            12,
            FontWeight.w600,
            t.id == selected.id ? Colors.white : AppColors.textMuted,
          ),
          shape: StadiumBorder(
            side: BorderSide(
              color: t.id == selected.id
                  ? AppColors.primary
                  : AppColors.borderStrong,
            ),
          ),
          onSelected: (_) => setState(() {
            _typeId = t.id;
            // Jenis tanpa lampiran: buang file yang terlanjur dipilih.
            if (!t.allowsAttachment) _attachment = null;
          }),
        ),
    ],
  );

  Widget _dateRow(LeaveType type) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(type.isHourly ? 'Tanggal *' : 'Tanggal Mulai *'),
            DateBox(
              value: _start,
              onChanged: (d) => setState(() {
                _start = d;
                if (_end.isBefore(d)) _end = d;
              }),
            ),
          ],
        ),
      ),
      if (!type.isHourly) ...[
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Tanggal Selesai *'),
              DateBox(
                value: _end,
                firstDate: _start,
                onChanged: (d) => setState(() => _end = d),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
