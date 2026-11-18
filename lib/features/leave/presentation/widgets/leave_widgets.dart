import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';

/// Widget kecil yang dipakai bersama oleh layar Pengajuan Izin & Pengajuan Cuti.

/// Tombol geser "Izin | Cuti" di atas form.
class LeaveKindToggle extends StatelessWidget {
  const LeaveKindToggle({super.key, required this.isLeave});

  /// true = sedang di form cuti.
  final bool isLeave;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool selected, String route) => Expanded(
      child: GestureDetector(
        onTap: selected ? null : () => context.pushReplacement(route),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: AppText.custom(
              14,
              FontWeight.w700,
              selected ? AppColors.primary : AppColors.textSubtle,
            ),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          tab('Izin', !isLeave, '/leave/permit'),
          tab('Cuti', isLeave, '/leave/annual'),
        ],
      ),
    );
  }
}

/// Label kolom form, mis. "Jenis Izin *".
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: AppText.custom(12, FontWeight.w600)),
  );
}

/// Kotak tanggal yang membuka kalender saat ditekan.
class DateBox extends StatelessWidget {
  const DateBox({
    super.key,
    required this.value,
    required this.onChanged,
    this.firstDate,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate:
              firstDate ?? DateTime.now().subtract(const Duration(days: 30)),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.borderStrong),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${Fmt.shortDayDate(value)} ${value.year}',
                style: AppText.custom(13, FontWeight.w500),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak abu "Durasi izin ........ 2 hari".
class DurationBox extends StatelessWidget {
  const DurationBox({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppText.small)),
        Text(
          value,
          style: AppText.custom(14, FontWeight.w700, AppColors.primary),
        ),
      ],
    ),
  );
}

/// Lampiran (PDF/JPG). Menampilkan file terpilih atau tombol "Tambah lampiran".
class AttachmentField extends StatelessWidget {
  const AttachmentField({
    super.key,
    required this.file,
    required this.onChanged,
    required this.emptyLabel,
  });

  final PlatformFile? file;
  final ValueChanged<PlatformFile?> onChanged;
  final String emptyLabel;

  Future<void> _pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg'],
    );
    if (files.isNotEmpty) onChanged(files.first);
  }

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return AppButton(
        label: emptyLabel,
        icon: Icons.attach_file,
        kind: ButtonKind.outline,
        height: 46,
        onPressed: _pick,
      );
    }
    final ext = (file!.extension ?? '').toUpperCase();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.redSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              ext,
              style: AppText.custom(11, FontWeight.w700, AppColors.red),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file!.name,
                  style: AppText.bodyStrong,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${((file!.lengthSync() ?? 0) / 1024).round()} KB · siap diunggah',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => onChanged(null),
          ),
        ],
      ),
    );
  }
}

/// Kartu "Alur Persetujuan": 1. atasan → 2. Admin SDM (LEAVE-05).
class ApprovalFlowCard extends StatelessWidget {
  const ApprovalFlowCard({super.key, required this.supervisorName});

  final String supervisorName;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Alur Persetujuan', style: AppText.cardTitle),
          const SizedBox(height: 12),
          FlowStep(
            number: 1,
            title: supervisorName,
            subtitle: 'Atasan',
            active: true,
          ),
          const SizedBox(height: 10),
          const FlowStep(
            number: 2,
            title: 'Admin SDM',
            subtitle: 'Verifikasi & pencatatan',
          ),
        ],
      ),
    );
  }
}

/// Jam mulai–selesai untuk jenis izin per jam (satuan 'hour').
class TimeRangeRow extends StatelessWidget {
  const TimeRangeRow({
    super.key,
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final TimeOfDay start;
  final TimeOfDay end;
  final ValueChanged<TimeOfDay> onStartChanged;
  final ValueChanged<TimeOfDay> onEndChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _box(context, 'Jam Mulai', start, onStartChanged)),
      const SizedBox(width: 10),
      Expanded(child: _box(context, 'Jam Selesai', end, onEndChanged)),
    ],
  );

  Widget _box(
    BuildContext context,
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
          hhmm(value).replaceAll(':', '.'),
          style: AppText.custom(13, FontWeight.w500),
        ),
        onPressed: () async {
          final t = await showTimePicker(context: context, initialTime: value);
          if (t != null) onPicked(t);
        },
      ),
    ],
  );
}

/// TimeOfDay → '08:00'
String hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Lampiran sesuai aturan jenis dari server: disembunyikan bila 'none',
/// berlabel wajib (*) bila [required].
class LeaveAttachmentField extends StatelessWidget {
  const LeaveAttachmentField({
    super.key,
    required this.allowed,
    required this.required,
    required this.file,
    required this.onChanged,
  });

  final bool allowed;
  final bool required;
  final PlatformFile? file;
  final ValueChanged<PlatformFile?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!allowed) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(required ? 'Lampiran *' : 'Lampiran (opsional)'),
        AttachmentField(
          file: file,
          emptyLabel: required
              ? 'Lampirkan dokumen pendukung (PDF/JPG)'
              : 'Tambah lampiran (PDF/JPG)',
          onChanged: onChanged,
        ),
      ],
    );
  }
}
