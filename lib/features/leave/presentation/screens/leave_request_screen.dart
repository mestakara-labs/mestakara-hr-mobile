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

/// Form Pengajuan Cuti (desain "Tahap Berikutnya / Pengajuan Cuti", LEAVE-02).
///
/// Alur: jenis cuti → tanggal mulai & selesai (durasi dihitung otomatis
/// sesuai satuan jenis) → alasan → pengganti → no. HP → lampiran → Kirim.
/// Peringatan (LEAVE-08) tampil bila kurang dari H-3; pengajuan tetap boleh
/// dikirim dan server yang memutuskan.
///
/// Tidak ada "sisa cuti": Karyawan Casual tidak punya saldo cuti (keputusan
/// pemilik 18 Nov 2026). Jenis cuti datang dari GET /mobile/leave-types.
class LeaveRequestScreen extends ConsumerStatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  ConsumerState<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends ConsumerState<LeaveRequestScreen> {
  String? _typeId; // null = jenis pertama dari server
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  late DateTime _start = _today().add(const Duration(days: 3));
  late DateTime _end = _start;
  final _reasonCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _substituteId;
  PlatformFile? _attachment;
  bool _sending = false;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  /// Jenis cuti aktif dari server (grup 'leave').
  List<LeaveType> _types() => (ref.watch(leaveTypesProvider).value ?? [])
      .where((t) => t.isLeave)
      .toList();

  LeaveType? _selected(List<LeaveType> types) => types.isEmpty
      ? null
      : types.firstWhere((t) => t.id == _typeId, orElse: () => types.first);

  /// Peringatan untuk pengguna (tidak memblokir pengiriman).
  List<String> _warnings(LeaveSummary? s) => s == null
      ? const []
      : leaveWarnings(summary: s, start: _start, today: _today());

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
        substituteId: _substituteId,
        phone: _phoneCtrl.text.trim(),
        attachmentBytes: await _attachment?.readAsBytes(),
        attachmentName: _attachment?.name,
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        showMessage(context, 'Pengajuan cuti terkirim ke atasan.');
        context.pop();
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final summary = ref.watch(leaveSummaryProvider).value;
    final substitutes = ref.watch(substitutesProvider).value ?? [];
    final typesValue = ref.watch(leaveTypesProvider);
    final type = _selected(_types());

    return SubPage(
      title: 'Pengajuan Cuti',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Kirim Pengajuan Cuti',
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
          const LeaveKindToggle(isLeave: true),
          const SizedBox(height: 16),
          if (summary != null)
            InfoBanner(
              'Pengajuan cuti minimal H-${summary.minNoticeDays} sebelum '
              'tanggal mulai.',
              icon: Icons.event_available_outlined,
              color: AppColors.primaryDark,
              background: AppColors.primarySoft,
            ),
          for (final w in _warnings(summary)) ...[
            const SizedBox(height: 8),
            InfoBanner(
              w,
              icon: Icons.warning_amber_rounded,
              color: AppColors.orange,
              background: AppColors.orangeSoft,
            ),
          ],
          const SizedBox(height: 16),
          AsyncView(
            value: typesValue,
            onRetry: () => ref.invalidate(leaveTypesProvider),
            builder: (_) => type == null
                ? const EmptyView(
                    'Belum ada jenis cuti yang aktif. Hubungi Admin SDM.',
                  )
                : _form(type, substitutes),
          ),
          const SizedBox(height: 16),
          ApprovalFlowCard(supervisorName: user.supervisorName),
        ],
      ),
    );
  }

  Widget _form(LeaveType type, List<Substitute> substitutes) {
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
              const FieldLabel('Jenis Cuti *'),
              DropdownButtonFormField<String>(
                initialValue: type.id,
                isExpanded: true,
                items: [
                  for (final t in _types())
                    DropdownMenuItem(value: t.id, child: Text(t.name)),
                ],
                onChanged: (v) => setState(() {
                  _typeId = v ?? _typeId;
                  final t = _selected(_types());
                  // Jenis tanpa lampiran: buang file yang terlanjur dipilih.
                  if (t != null && !t.allowsAttachment) _attachment = null;
                }),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FieldLabel(
                          type.isHourly ? 'Tanggal *' : 'Tanggal Mulai *',
                        ),
                        DateBox(
                          value: _start,
                          firstDate: _today(),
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
              ),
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
                label: switch (type.unit) {
                  'workday' => 'Durasi cuti (hari kerja)',
                  'hour' => 'Durasi cuti',
                  _ => 'Durasi cuti (hari kalender)',
                },
                value: type.isHourly
                    ? '${permitHours(hhmm(_startTime), hhmm(_endTime))} jam'
                    : '$days hari',
              ),
              const FieldLabel('Alasan Cuti *'),
              TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Tulis alasan cuti',
                ),
              ),
              const FieldLabel('Pengganti Selama Cuti'),
              DropdownButtonFormField<String>(
                initialValue: _substituteId,
                isExpanded: true,
                hint: const Text('Pilih rekan pengganti'),
                items: [
                  for (final s in substitutes)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        '${s.name} · ${s.position}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _substituteId = v),
              ),
              const FieldLabel('No. HP yang Dapat Dihubungi'),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '08xx-xxxx-xxxx'),
              ),
              const SizedBox(height: 4),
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
}
