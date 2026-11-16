import '../../../core/formatters.dart';
import '../domain/approval_entities.dart';

/// Teks tampilan untuk [ApprovalItem].
extension ApprovalItemLabels on ApprovalItem {
  String get initials => Fmt.initials(employeeName);

  /// "Cuti" atau "Izin" (badge di kanan atas kartu).
  String get kindLabel => request.isLeave ? 'Cuti' : 'Izin';
}
