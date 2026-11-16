/// Keterangan dinas luar (DL-03), lapisan domain (Dart murni).
///
/// Tidak punya endpoint sendiri: ikut terkirim di payload absen masuk
/// mode Dinas Luar (lihat lib/shared/data/field_duty_mapper.dart).
class FieldDutyInfo {
  const FieldDutyInfo({
    this.destination = '',
    this.agenda = '',
    this.party = '',
    this.letterNumber = '',
    this.estimatedEnd,
    this.attachmentName,
  });

  /// Wajib: tujuan/lokasi kegiatan.
  final String destination;

  /// Wajib: agenda/kegiatan.
  final String agenda;

  /// Opsional: instansi/pihak yang ditemui.
  final String party;

  /// Opsional: nomor surat tugas.
  final String letterNumber;

  /// Wajib: estimasi selesai, format '15:00'.
  final String? estimatedEnd;

  /// Opsional: nama file surat tugas.
  final String? attachmentName;

  /// true jika semua isian wajib sudah diisi.
  bool get isComplete =>
      destination.trim().isNotEmpty &&
      agenda.trim().isNotEmpty &&
      estimatedEnd != null;
}
