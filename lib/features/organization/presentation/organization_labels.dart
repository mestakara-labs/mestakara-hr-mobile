import '../../../core/formatters.dart';
import '../domain/organization_entities.dart';

/// Teks tampilan untuk [WorkGroup].
extension WorkGroupLabels on WorkGroup {
  /// "Blok A (50 m), Blok B (80 m)"
  String get locationsLabel =>
      locations.map((l) => '${l.name} (${l.radiusM} m)').join(', ');
}

/// Teks tampilan untuk [Assignment].
extension AssignmentLabels on Assignment {
  /// "1 Jan 2025 – sekarang · 1 th 10 bln"
  String get periodLabel {
    final start = startDate == null ? '-' : Fmt.date(startDate!);
    final end = endDate == null ? 'sekarang' : Fmt.date(endDate!);
    return '$start – $end · $duration';
  }
}
