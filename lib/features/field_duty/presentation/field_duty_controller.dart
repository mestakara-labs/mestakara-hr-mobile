import 'package:flutter/material.dart';

import '../../../shared/data/field_duty_mapper.dart';
import '../domain/field_duty_entities.dart';

/// State isian keterangan dinas luar (DL-03) di layar absen.
///
/// Sengaja tetap ChangeNotifier milik layar absen (state form sementara,
/// memegang TextEditingController); akan dipindah ke Notifier absen saat
/// fitur attendance direfactor (fase 4).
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

  /// Isian saat ini sebagai entity domain.
  FieldDutyInfo get value => FieldDutyInfo(
    destination: destination.text,
    agenda: agenda.text,
    party: party.text,
    letterNumber: letterNumber.text,
    estimatedEnd: estimatedEnd == null ? null : hhmm(estimatedEnd!),
    attachmentName: attachmentName,
  );

  /// true jika semua isian wajib sudah diisi.
  bool get isComplete => value.isComplete;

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
  Map<String, dynamic> toPayload() => fieldDutyToJson(value);

  @override
  void dispose() {
    for (final c in [destination, agenda, party, letterNumber]) {
      c.dispose();
    }
    super.dispose();
  }
}

/// TimeOfDay → '15:00'
String hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
