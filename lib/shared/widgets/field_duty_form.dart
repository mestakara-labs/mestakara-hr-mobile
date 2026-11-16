import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/field_duty/domain/field_duty_entities.dart';

/// Kartu "Keterangan Dinas Luar" (desain "Absen Masuk – Dinas Luar").
///
/// Milik fitur field_duty, tetapi hanya ditampilkan di layar absen; berada di
/// lib/shared/ karena fitur hanya boleh import `domain/` fitur lain.
///
/// Isian disimpan pemanggil (state layar absen) sebagai [FieldDutyInfo]
/// lewat [onChanged]. Widget ini hanya memegang TextEditingController untuk
/// kolom teks; nilainya diambil dari [value] saat dibuat, sehingga isian tetap
/// ada walau mode absen sempat diganti lalu kembali ke Dinas Luar.
class FieldDutyForm extends StatefulWidget {
  const FieldDutyForm({super.key, required this.value, required this.onChanged});

  final FieldDutyInfo value;
  final ValueChanged<FieldDutyInfo> onChanged;

  @override
  State<FieldDutyForm> createState() => _FieldDutyFormState();
}

class _FieldDutyFormState extends State<FieldDutyForm> {
  late final _destination = TextEditingController(text: widget.value.destination);
  late final _agenda = TextEditingController(text: widget.value.agenda);
  late final _party = TextEditingController(text: widget.value.party);
  late final _letterNumber = TextEditingController(text: widget.value.letterNumber);

  List<TextEditingController> get _texts => [_destination, _agenda, _party, _letterNumber];

  @override
  void initState() {
    super.initState();
    for (final c in _texts) {
      c.addListener(_emit);
    }
  }

  @override
  void dispose() {
    for (final c in _texts) {
      c.dispose();
    }
    super.dispose();
  }

  void _emit({String? estimatedEnd, String? attachmentName}) => widget.onChanged(
    FieldDutyInfo(
      destination: _destination.text,
      agenda: _agenda.text,
      party: _party.text,
      letterNumber: _letterNumber.text,
      estimatedEnd: estimatedEnd ?? widget.value.estimatedEnd,
      attachmentName: attachmentName ?? widget.value.attachmentName,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Keterangan Dinas Luar', style: AppText.custom(14, FontWeight.w700))),
              Text('* Wajib diisi', style: AppText.custom(11, FontWeight.w500, AppColors.orange)),
            ],
          ),
          const SizedBox(height: 12),
          _label('Tujuan / Lokasi Kegiatan *'),
          TextField(
            controller: _destination,
            decoration: const InputDecoration(hintText: 'Contoh: Dinas Pariwisata Prov. Jawa Barat'),
          ),
          const SizedBox(height: 12),
          _label('Agenda / Kegiatan *'),
          TextField(
            controller: _agenda,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'Contoh: Mendampingi rombongan tamu wisata'),
          ),
          const SizedBox(height: 12),
          _label('Instansi / Pihak yang Ditemui'),
          TextField(
            controller: _party,
            decoration: const InputDecoration(hintText: 'Contoh: Kabid Destinasi Wisata'),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_label('Estimasi Selesai *'), _timeField(context)],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('No. Surat Tugas'),
                    TextField(
                      controller: _letterNumber,
                      decoration: const InputDecoration(hintText: 'Opsional'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _attachmentButton(),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: AppText.custom(12, FontWeight.w600)),
  );

  Widget _timeField(BuildContext context) {
    final t = timeOfDayFromHhmm(widget.value.estimatedEnd);
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: t ?? const TimeOfDay(hour: 15, minute: 0),
        );
        if (picked != null && mounted) _emit(estimatedEnd: hhmm(picked));
      },
      child: InputDecorator(
        decoration: const InputDecoration(suffixIcon: Icon(Icons.schedule)),
        child: Text(
          t == null
              ? 'Pilih jam'
              : '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')} WIB',
          style: AppText.custom(14, FontWeight.w400, t == null ? AppColors.textFaint : AppColors.text),
        ),
      ),
    );
  }

  Widget _attachmentButton() => OutlinedButton.icon(
    onPressed: () async {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg'],
      );
      // TODO(lampiran): simpan path file untuk diunggah setelah endpoint
      // upload tersedia; sementara yang dikirim hanya nama file.
      if (files.isNotEmpty && mounted) _emit(attachmentName: files.first.name);
    },
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.borderStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: const Icon(Icons.attach_file, size: 18),
    label: Text(
      widget.value.attachmentName ?? 'Lampirkan surat tugas (PDF/JPG, opsional)',
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// TimeOfDay → '15:00'
String hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// '15:00' → TimeOfDay (null bila kosong/tidak valid).
TimeOfDay? timeOfDayFromHhmm(String? value) {
  final parts = value?.split(':');
  if (parts == null || parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}
