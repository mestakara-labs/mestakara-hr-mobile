import '../../features/field_duty/domain/field_duty_entities.dart';

/// Bagian `field_duty` pada payload absen. Hanya dipanggil bila
/// [FieldDutyInfo.isComplete].
///
/// Diletakkan di lib/shared/ karena payload absen dirangkai oleh fitur
/// absensi (attendance_mapper.dart), sedangkan fitur hanya boleh import
/// `domain/` milik fitur lain (tool/check_imports.dart).
///
/// TODO(lampiran): unggah file lampiran setelah endpoint upload tersedia;
/// sementara yang dikirim hanya nama file.
Map<String, dynamic> fieldDutyToJson(FieldDutyInfo info) => {
  'destination': info.destination.trim(),
  'agenda': info.agenda.trim(),
  'party': _orNull(info.party),
  'estimated_end': info.estimatedEnd,
  'letter_number': _orNull(info.letterNumber),
  'attachment_name': info.attachmentName,
};

String? _orNull(String value) => value.trim().isEmpty ? null : value.trim();
