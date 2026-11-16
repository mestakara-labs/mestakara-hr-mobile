/// Entity upah & slip (PRD 4.11). Dart murni: tanpa JSON, tanpa UI.
///
/// Semua nilai dihitung server (PAY-05) — aplikasi hanya menampilkan.
library;

/// Satu baris rincian slip, mis. "Premi hadir penuh · Rp500.000".
class PayLine {
  const PayLine(this.label, this.amount);

  final String label;
  final num amount;
}

/// Slip upah satu periode. Semua nilai dihitung server (PAY-05) —
/// aplikasi hanya menampilkan.
class Payslip {
  const Payslip({
    required this.period,
    required this.periodLabel,
    required this.isLocked,
    required this.scheme,
    required this.hke,
    required this.presentDays,
    required this.earnings,
    required this.deductions,
    required this.grossPay,
    required this.totalDeductions,
    required this.netPay,
    required this.bankName,
    required this.bankAccountMasked,
    required this.bankHolder,
    this.employeeName,
    this.registrationNumber,
    this.positionName,
    this.subUnitName,
    this.pdfUrl,
  });

  final String period; // 2026-10
  final String periodLabel; // Oktober 2026
  final bool isLocked; // slip hanya tampil setelah dikunci (PAY-02)
  final String scheme; // Harian (Casual)
  final int hke; // hari kerja efektif
  final int presentDays;
  final List<PayLine> earnings;
  final List<PayLine> deductions;
  final num grossPay;
  final num totalDeductions;
  final num netPay;
  final String bankName;
  final String bankAccountMasked; // sudah disamarkan oleh server
  final String bankHolder;

  // Hanya ada di detail slip.
  final String? employeeName;
  final String? registrationNumber;
  final String? positionName;
  final String? subUnitName;
  final String? pdfUrl;
}

/// Isi halaman Upah: daftar slip + catatan periode draf.
class PayslipList {
  const PayslipList({required this.items, this.draftNote});

  /// Urut dari periode terbaru.
  final List<Payslip> items;
  final String? draftNote;

  Payslip? get latest => items.isEmpty ? null : items.first;
}
