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

/// Form Pengajuan Izin (desain "Tahap Berikutnya / Pengajuan Izin", LEAVE-03).
///
/// Alur: pilih jenis izin → tanggal → sepanjang hari atau per jam →
/// keterangan → lampiran → Kirim. Izin sakit lebih dari 1 hari wajib
/// melampirkan surat keterangan dokter (LEAVE-04).
class PermitRequestScreen extends ConsumerStatefulWidget {
  const PermitRequestScreen({super.key});

  @override
  ConsumerState<PermitRequestScreen> createState() =>
      _PermitRequestScreenState();
}

class _PermitRequestScreenState extends ConsumerState<PermitRequestScreen> {
  String _type = permitTypes.first;
  DateTime _start = _today();
  DateTime _end = _today();
  bool _allDay = true;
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

  int get _days => countWorkDays(_start, _end);
  int get _hours {
    final minutes =
        (_endTime.hour * 60 + _endTime.minute) -
        (_startTime.hour * 60 + _startTime.minute);
    return (minutes / 60).ceil();
  }

  /// Surat dokter wajib untuk izin sakit lebih dari 1 hari.
  bool get _needsDoctorLetter => _type == 'Sakit' && _allDay && _days > 1;

  /// Pesan kesalahan form, atau null bila sudah lengkap.
  String? _validate() {
    if (_end.isBefore(_start)) {
      return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
    }
    if (!_allDay && _hours <= 0) return 'Jam selesai harus setelah jam mulai.';
    if (_reasonCtrl.text.trim().isEmpty) return 'Keterangan wajib diisi.';
    if (_needsDoctorLetter && _attachment == null) {
      return 'Izin sakit lebih dari 1 hari wajib melampirkan surat keterangan dokter.';
    }
    return null;
  }

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      showMessage(context, error, error: true);
      return;
    }

    setState(() => _sending = true);
    try {
      await LeaveApi.submit(
        kind: 'permit',
        type: _type,
        startDate: _start,
        endDate: _allDay ? _end : _start,
        allDay: _allDay,
        startTime: _allDay ? null : _hhmm(_startTime),
        endTime: _allDay ? null : _hhmm(_endTime),
        reason: _reasonCtrl.text.trim(),
        attachmentBytes: await _attachment?.readAsBytes(),
        attachmentName: _attachment?.name,
      );
      if (!mounted) return;
      showMessage(context, 'Pengajuan izin terkirim ke atasan.');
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

    return SubPage(
      title: 'Pengajuan Izin',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Kirim Pengajuan Izin',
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
          const LeaveKindToggle(isLeave: false),
          const SizedBox(height: 16),
          const InfoBanner(
            'Izin sakit lebih dari 1 hari wajib melampirkan surat keterangan dokter.',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FieldLabel('Jenis Izin *'),
                _typeChips(),
                _dateRow(),
                const SizedBox(height: 16),
                _allDaySwitch(),
                if (!_allDay) _timeRow(),
                DurationBox(
                  label: 'Durasi izin',
                  value: _allDay ? '$_days hari' : '$_hours jam',
                ),
                const FieldLabel('Keterangan *'),
                TextField(
                  controller: _reasonCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Tulis keterangan izin',
                  ),
                ),
                FieldLabel(
                  _needsDoctorLetter
                      ? 'Surat Keterangan Dokter *'
                      : 'Lampiran (opsional)',
                ),
                AttachmentField(
                  file: _attachment,
                  emptyLabel: _needsDoctorLetter
                      ? 'Lampirkan surat dokter (PDF/JPG)'
                      : 'Tambah lampiran (PDF/JPG)',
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

  Widget _typeChips() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final t in permitTypes)
        ChoiceChip(
          label: Text(t),
          selected: t == _type,
          showCheckmark: true,
          checkmarkColor: Colors.white,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          labelStyle: AppText.custom(
            12,
            FontWeight.w600,
            t == _type ? Colors.white : AppColors.textMuted,
          ),
          shape: StadiumBorder(
            side: BorderSide(
              color: t == _type ? AppColors.primary : AppColors.borderStrong,
            ),
          ),
          onSelected: (_) => setState(() => _type = t),
        ),
    ],
  );

  Widget _dateRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Tanggal Mulai *'),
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
      if (_allDay) ...[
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

  Widget _allDaySwitch() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Izin sepanjang hari', style: AppText.label),
            Text('Matikan untuk izin per jam', style: AppText.caption),
          ],
        ),
      ),
      Switch(
        value: _allDay,
        activeTrackColor: AppColors.primary,
        onChanged: (v) => setState(() => _allDay = v),
      ),
    ],
  );

  Widget _timeRow() => Row(
    children: [
      Expanded(child: _timeBox('Jam Mulai', _startTime, (t) => _startTime = t)),
      const SizedBox(width: 10),
      Expanded(child: _timeBox('Jam Selesai', _endTime, (t) => _endTime = t)),
    ],
  );

  Widget _timeBox(
    String label,
    TimeOfDay value,
    ValueChanged<TimeOfDay> onPicked,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: AppColors.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.schedule, size: 18),
        label: Text(
          _hhmm(value).replaceAll(':', '.'),
          style: AppText.custom(13, FontWeight.w500),
        ),
        onPressed: () async {
          final t = await showTimePicker(context: context, initialTime: value);
          if (t != null) setState(() => onPicked(t));
        },
      ),
    ],
  );
}

/// TimeOfDay → '08:00'
String _hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
