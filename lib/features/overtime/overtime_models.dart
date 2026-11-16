import '../../core/formatters.dart';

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

  /// "16.00 – 19.00"
  String get timeRange => '${startTime.replaceAll(':', '.')} – ${endTime.replaceAll(':', '.')}';

  /// "3 jam" / "1,5 jam"
  String get hoursLabel {
    final text = hours % 1 == 0 ? hours.toInt().toString() : hours.toStringAsFixed(1).replaceAll('.', ',');
    return '$text jam';
  }

  String get sourceLabel => switch (source) {
    'mobile' => 'Dicatat via Mobile',
    'admin' => 'Diinput Admin SDM',
    'system' => 'Rekomendasi sistem',
    _ => source,
  };

  factory OvertimeEntry.fromJson(Map<String, dynamic> j) => OvertimeEntry(
    id: j['id'].toString(),
    date: parseDate(j['date']) ?? DateTime.now(),
    startTime: j['start_time'] ?? '',
    endTime: j['end_time'] ?? '',
    hours: j['hours'] as num? ?? 0,
    description: j['description'] ?? '',
    type: j['type'] ?? 'Reguler',
    source: j['source'] ?? 'mobile',
    status: j['status'] ?? 'pending',
  );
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

  factory OvertimeMonth.fromJson(Map<String, dynamic> j) {
    final s = j['summary'] as Map<String, dynamic>? ?? {};
    return OvertimeMonth(
      totalHours: s['total_hours'] as num? ?? 0,
      count: s['count'] ?? 0,
      maxHoursPerDay: s['max_hours_per_day'] as num? ?? 0,
      maxHoursPerWeek: s['max_hours_per_week'] as num? ?? 0,
      estimatedPay: s['estimated_pay'] as num? ?? 0,
      rulesNote: j['rules_note'] ?? '',
      items: (j['items'] as List? ?? []).map((e) => OvertimeEntry.fromJson(e)).toList(),
    );
  }
}
