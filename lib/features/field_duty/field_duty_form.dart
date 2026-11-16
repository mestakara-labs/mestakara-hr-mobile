import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Isian keterangan dinas luar (DL-03).
///
/// Wajib: tujuan/lokasi kegiatan, agenda, estimasi selesai.
/// Opsional: instansi/pihak ditemui, nomor surat tugas, lampiran surat tugas.
class FieldDutyController extends ChangeNotifier {
  final destination = TextEditingController();
  final agenda = TextEditingController();
  final party = TextEditingController();
  final letterNumber = TextEditingController();
  TimeOfDay? estimatedEnd;
  String? attachmentPath;
  String? attachmentName;

  FieldDutyController() {
    for (final c in [destination, agenda, party, letterNumber]) {
      c.addListener(notifyListeners);
    }
  }

  /// true jika semua isian wajib sudah diisi.
  bool get isComplete =>
      destination.text.trim().isNotEmpty &&
      agenda.text.trim().isNotEmpty &&
      estimatedEnd != null;

  void setEstimatedEnd(TimeOfDay value) {
    estimatedEnd = value;
    notifyListeners();
  }

  void setAttachment(String path, String name) {
    attachmentPath = path;
    attachmentName = name;
    notifyListeners();
  }

  /// Bagian `field_duty` pada payload absen.
  /// TODO(lampiran): unggah file lampiran setelah endpoint upload tersedia;
  /// sementara yang dikirim hanya nama file.
  Map<String, dynamic> toPayload() => {
    'destination': destination.text.trim(),
    'agenda': agenda.text.trim(),
    'party': party.text.trim().isEmpty ? null : party.text.trim(),
    'estimated_end':
        '${estimatedEnd!.hour.toString().padLeft(2, '0')}:${estimatedEnd!.minute.toString().padLeft(2, '0')}',
    'letter_number': letterNumber.text.trim().isEmpty ? null : letterNumber.text.trim(),
    'attachment_name': attachmentName,
  };

  @override
  void dispose() {
    for (final c in [destination, agenda, party, letterNumber]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// Kartu "Keterangan Dinas Luar" (desain "Absen Masuk – Dinas Luar").
class FieldDutyForm extends StatelessWidget {
  const FieldDutyForm({super.key, required this.controller});

  final FieldDutyController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Container(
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
              controller: controller.destination,
              decoration: const InputDecoration(hintText: 'Contoh: Dinas Pariwisata Prov. Jawa Barat'),
            ),
            const SizedBox(height: 12),
            _label('Agenda / Kegiatan *'),
            TextField(
              controller: controller.agenda,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Contoh: Mendampingi rombongan tamu wisata'),
            ),
            const SizedBox(height: 12),
            _label('Instansi / Pihak yang Ditemui'),
            TextField(
              controller: controller.party,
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
                        controller: controller.letterNumber,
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
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: AppText.custom(12, FontWeight.w600)),
  );

  Widget _timeField(BuildContext context) {
    final t = controller.estimatedEnd;
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: t ?? const TimeOfDay(hour: 15, minute: 0),
        );
        if (picked != null) controller.setEstimatedEnd(picked);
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
      if (files.isNotEmpty) controller.setAttachment(files.first.path ?? '', files.first.name);
    },
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.borderStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: const Icon(Icons.attach_file, size: 18),
    label: Text(
      controller.attachmentName ?? 'Lampirkan surat tugas (PDF/JPG, opsional)',
      overflow: TextOverflow.ellipsis,
    ),
  );
}
