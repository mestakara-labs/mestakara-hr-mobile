import '../domain/payroll_entities.dart';

/// JSON API → entity upah & slip. Satu-satunya tempat nama kolom API dikenal.

PayLine payLineFromJson(Map<String, dynamic> j) =>
    PayLine(j['label'] ?? '', j['amount'] as num? ?? 0);

Payslip payslipFromJson(Map<String, dynamic> j) {
  final bank = j['bank'] as Map<String, dynamic>? ?? {};
  final employee = j['employee'] as Map<String, dynamic>?;
  List<PayLine> lines(String key) =>
      (j[key] as List? ?? []).map((e) => payLineFromJson(e)).toList();
  return Payslip(
    period: j['period'] ?? '',
    periodLabel: j['period_label'] ?? '',
    isLocked: j['status'] == 'locked',
    scheme: j['scheme'] ?? '',
    hke: j['hke'] ?? 0,
    presentDays: j['present_days'] ?? 0,
    earnings: lines('earnings'),
    deductions: lines('deductions'),
    grossPay: j['gross_pay'] ?? 0,
    totalDeductions: j['total_deductions'] ?? 0,
    netPay: j['net_pay'] ?? 0,
    bankName: bank['name'] ?? '-',
    bankAccountMasked: bank['account_masked'] ?? '',
    bankHolder: bank['holder'] ?? '',
    employeeName: employee?['name'],
    registrationNumber: employee?['registration_number'],
    positionName: employee?['position_name'],
    subUnitName: employee?['sub_unit_name'],
    pdfUrl: j['pdf_url'],
  );
}

PayslipList payslipListFromJson(Map<String, dynamic> j) => PayslipList(
  items: (j['items'] as List? ?? []).map((e) => payslipFromJson(e)).toList(),
  draftNote: j['draft_note'],
);
