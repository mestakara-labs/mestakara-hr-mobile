import '../../../core/formatters.dart';
import '../domain/overtime_entities.dart';

/// JSON API → entity lembur. Satu-satunya tempat nama kolom API dikenal.

OvertimeEntry overtimeEntryFromJson(Map<String, dynamic> j) => OvertimeEntry(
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

OvertimeMonth overtimeMonthFromJson(Map<String, dynamic> j) {
  final s = j['summary'] as Map<String, dynamic>? ?? {};
  return OvertimeMonth(
    totalHours: s['total_hours'] as num? ?? 0,
    count: s['count'] ?? 0,
    maxHoursPerDay: s['max_hours_per_day'] as num? ?? 0,
    maxHoursPerWeek: s['max_hours_per_week'] as num? ?? 0,
    estimatedPay: s['estimated_pay'] as num? ?? 0,
    rulesNote: j['rules_note'] ?? '',
    items: (j['items'] as List? ?? [])
        .map((e) => overtimeEntryFromJson(e))
        .toList(),
  );
}

/// Isian form → body POST /mobile/overtimes.
Map<String, dynamic> overtimeSubmissionToFields(OvertimeSubmission s) => {
  'date': Fmt.apiDate(s.date),
  'start_time': s.startTime,
  'end_time': s.endTime,
  'description': s.description,
};
