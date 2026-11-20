import '../../../core/formatters.dart';
import '../../../shared/labels/leave_request_labels.dart';
import '../domain/approval_entities.dart';

/// Teks tampilan untuk [ApprovalItem].
extension ApprovalItemLabels on ApprovalItem {
  String get initials => Fmt.initials(employeeName);

  /// "Cuti", "Izin", "Lembur", atau "Dinas Luar" (badge kanan atas kartu).
  String get kindLabel => request.kindName;
}
