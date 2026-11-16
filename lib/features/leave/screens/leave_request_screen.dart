import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/api_client.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/session.dart';
import '../leave_api.dart';
import '../leave_models.dart';
import '../leave_widgets.dart';

/// Form Pengajuan Cuti (desain "Tahap Berikutnya / Pengajuan Cuti", LEAVE-02).
///
/// Alur: jenis cuti → tanggal mulai & selesai (durasi hari kerja dihitung
/// otomatis) → alasan → pengganti → no. HP → lampiran opsional → Kirim.
/// Peringatan (LEAVE-08) tampil bila kurang dari H-3 atau melebihi sisa
/// cuti; pengajuan tetap boleh dikirim dan server yang memutuskan.
class LeaveRequestScreen extends ConsumerStatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  ConsumerState<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends ConsumerState<LeaveRequestScreen> {
  String _type = leaveTypes.first;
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

  int get _days => countWorkDays(_start, _end);

  /// Peringatan untuk pengguna (tidak memblokir pengiriman).
  List<String> _warnings(LeaveSummary? s) {
    if (s == null) return [];
    return [
      if (_start.difference(_today()).inDays < s.minNoticeDays)
        'Pengajuan kurang dari H-${s.minNoticeDays} sebelum tanggal mulai.',
      if (_type == 'Cuti Tahunan' && _days > s.annualRemaining)
        'Durasi $_days hari melebihi sisa cuti tahunan (${s.annualRemaining} hari).',
    ];
  }

  Future<void> _submit() async {
    if (_end.isBefore(_start)) {
      showMessage(
        context,
        'Tanggal selesai tidak boleh sebelum tanggal mulai.',
        error: true,
      );
      return;
    }
    if (_days == 0) {
      showMessage(
        context,
        'Rentang tanggal tidak berisi hari kerja.',
        error: true,
      );
      return;
    }
    if (_reasonCtrl.text.trim().isEmpty) {
      showMessage(context, 'Alasan cuti wajib diisi.', error: true);
      return;
    }

    setState(() => _sending = true);
    try {
      await LeaveApi.submit(
        kind: 'leave',
        type: _type,
        startDate: _start,
        endDate: _end,
        allDay: true,
        reason: _reasonCtrl.text.trim(),
        substituteId: _substituteId,
        phone: _phoneCtrl.text.trim(),
        attachmentBytes: await _attachment?.readAsBytes(),
        attachmentName: _attachment?.name,
      );
      if (!mounted) return;
      showMessage(context, 'Pengajuan cuti terkirim ke atasan.');
      context.pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final summary = ref.watch(leaveSummaryProvider).value;
    final substitutes = ref.watch(substitutesProvider).value ?? [];

    return SubPage(
      title: 'Pengajuan Cuti',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Kirim Pengajuan Cuti',
            icon: Icons.send_outlined,
            loading: _sending,
            onPressed: _submit,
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
              'Sisa cuti tahunan Anda ${summary.annualRemaining} hari. Pengajuan minimal '
              'H-${summary.minNoticeDays} sebelum tanggal mulai.',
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
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FieldLabel('Jenis Cuti *'),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  items: [
                    for (final t in leaveTypes)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() => _type = v ?? _type),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FieldLabel('Tanggal Mulai *'),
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
                ),
                DurationBox(
                  label: 'Durasi cuti (hari kerja)',
                  value: '$_days hari',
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
                const SizedBox(height: 16),
                AttachmentField(
                  file: _attachment,
                  emptyLabel: 'Tambah lampiran pendukung (opsional)',
                  onChanged: (f) => setState(() => _attachment = f),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ApprovalFlowCard(supervisorName: user.supervisorName),
        ],
      ),
    );
  }
}
