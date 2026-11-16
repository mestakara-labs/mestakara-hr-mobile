/// Entity fitur lembur (lapisan domain, Dart murni).
///
/// Parsing JSON ada di data/overtime_mapper.dart; teks tampilan (rentang
/// jam, label durasi & sumber) ada di presentation/overtime_labels.dart.
library;

/// Satu catatan lembur per hari (OT-02).
class OvertimeEntry {
  const OvertimeEntry({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.hours,
    required this.description,
    required this.type,
    required this.source,
    required this.status,
  });

  final String id;
  final DateTime date;
  final String startTime; // "16:00"
  final String endTime; // "19:00"
  final num hours;
  final String description;
  final String type; // mis. "Reguler"
  final String source; // mobile | admin | system
  final String status; // pending | approved | rejected
}

/// Rekap lembur satu bulan (OT-01).
class OvertimeMonth {
  const OvertimeMonth({
    required this.totalHours,
    required this.count,
    required this.maxHoursPerDay,
    required this.maxHoursPerWeek,
    required this.estimatedPay,
    required this.rulesNote,
    required this.items,
  });

  final num totalHours;
  final int count;
  final num maxHoursPerDay;
  final num maxHoursPerWeek;
  final num estimatedPay;

  /// Keterangan batas waktu & aturan dari server (OT-04).
  final String rulesNote;
  final List<OvertimeEntry> items;
}

/// Isian form "Catat Lembur" yang akan dikirim (OT-03).
class OvertimeSubmission {
  const OvertimeSubmission({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.description,
  });

  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final String description;
}
