import '../../schedule/domain/schedule_entities.dart';

/// Satu notifikasi dari server.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.period,
  });

  final String id;

  /// Jenis, mis. reminder_clock_in, reminder_clock_out, period_lock,
  /// sync_success, correction, payslip_published.
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  /// Periode slip upah 'YYYY-MM' (data.period), khusus payslip_published.
  final String? period;

  /// Notifikasi slip upah yang bisa dibuka ke slip periodenya.
  bool get opensPayslip => type == 'payslip_published' && period != null;

  AppNotification markRead() => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
    period: period,
  );
}

/// Gabungkan notifikasi slip upah ganda untuk periode yang sama.
///
/// Superadmin bisa mengirim ulang 'payslip_published' walau slip sudah
/// dibuka, sehingga server bisa punya beberapa baris untuk satu periode.
/// Yang ditampilkan hanya yang terbaru (urutan [items] dipertahankan);
/// dianggap belum dibaca bila salah satunya belum dibaca.
List<AppNotification> collapsePayslipDuplicates(List<AppNotification> items) {
  final newest = <String, AppNotification>{};
  final unreadPeriods = <String>{};
  for (final n in items) {
    if (!n.opensPayslip) continue;
    final current = newest[n.period!];
    if (current == null || n.createdAt.isAfter(current.createdAt)) {
      newest[n.period!] = n;
    }
    if (!n.isRead) unreadPeriods.add(n.period!);
  }
  return [
    for (final n in items)
      if (!n.opensPayslip)
        n
      else if (identical(newest[n.period!], n))
        n.isRead && unreadPeriods.contains(n.period!)
            ? AppNotification(
                id: n.id,
                type: n.type,
                title: n.title,
                body: n.body,
                createdAt: n.createdAt,
                isRead: false,
                period: n.period,
              )
            : n,
  ];
}

enum AttendanceReminderKind { clockIn, clockOut }

/// Satu pengingat absen lokal (NOTIF-01) yang akan dijadwalkan di HP.
///
/// Hanya memuat KAPAN dan UNTUK SHIFT APA; teks notifikasi disusun di
/// lapisan data (data/local_notifications.dart).
class AttendanceReminder {
  const AttendanceReminder({required this.kind, required this.at, required this.day});

  final AttendanceReminderKind kind;
  final DateTime at;
  final ScheduleDay day;
}
