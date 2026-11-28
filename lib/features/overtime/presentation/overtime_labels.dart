import '../../../shared/widgets/widgets.dart';
import '../domain/overtime_entities.dart';

/// Teks tampilan fitur lembur.

/// "16:00" → "16.00"; null/kosong → "--.--".
String otTime(String? hhmm) =>
    (hhmm == null || hhmm.isEmpty) ? '--.--' : hhmm.replaceAll(':', '.');

/// "3 jam" / "1,5 jam"
String otHours(num hours) {
  final text = hours % 1 == 0
      ? hours.toInt().toString()
      : hours.toStringAsFixed(1).replaceAll('.', ',');
  return '$text jam';
}

/// Label & warna status kiriman / baris.
(String, Tone) otStatus(String status, {String? stage}) => switch (status) {
  'approved' => ('Disetujui', Tone.green),
  'rejected' => ('Ditolak', Tone.red),
  'partial' => ('Sebagian disetujui', Tone.blue),
  _ => (
    stage == 'pending_hr' ? 'Menunggu Superadmin' : 'Menunggu atasan',
    Tone.orange,
  ),
};

extension OvertimeBatchLabels on OvertimeBatch {
  /// "16.00 – 19.00"
  String get timeRange => '${otTime(startTime)} – ${otTime(endTime)}';

  /// "3 jam" per orang.
  String get hoursLabel => otHours(hours);

  /// Asal catatan lembur.
  String get sourceLabel => switch (source) {
    'mobile' => 'Pengajuan Mandor',
    'admin' => 'Diinput Superadmin',
    'system' => 'Rekomendasi sistem',
    _ => source,
  };

  /// "Oleh Dewi Lestari · Mandor Regu Petik A"
  String? get submittedByLabel {
    final by = submittedBy;
    if (by == null) return null;
    final title = by.positionTitle;
    return 'Oleh ${by.name}${title == null || title.isEmpty ? '' : ' · $title'}';
  }
}

extension OvertimeRowLabels on OvertimeRow {
  /// Jam yang berlaku: disetujui bila ada, selain itu yang diajukan.
  String get timeRange => isApproved && approvedStartTime != null
      ? '${otTime(approvedStartTime)} – ${otTime(approvedEndTime)}'
      : '${otTime(startTime)} – ${otTime(endTime)}';

  String get hoursLabel => otHours(isApproved ? (approvedHours ?? hours) : hours);
}
