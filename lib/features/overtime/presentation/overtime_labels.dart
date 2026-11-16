import '../domain/overtime_entities.dart';

/// Teks tampilan untuk [OvertimeEntry].
extension OvertimeEntryLabels on OvertimeEntry {
  /// "16.00 – 19.00"
  String get timeRange =>
      '${startTime.replaceAll(':', '.')} – ${endTime.replaceAll(':', '.')}';

  /// "3 jam" / "1,5 jam"
  String get hoursLabel {
    final text = hours % 1 == 0
        ? hours.toInt().toString()
        : hours.toStringAsFixed(1).replaceAll('.', ',');
    return '$text jam';
  }

  String get sourceLabel => switch (source) {
    'mobile' => 'Dicatat via Mobile',
    'admin' => 'Diinput Admin SDM',
    'system' => 'Rekomendasi sistem',
    _ => source,
  };
}
