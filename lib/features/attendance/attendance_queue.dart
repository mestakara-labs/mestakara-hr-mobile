import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/local_db.dart';
import '../../core/token_storage.dart';

/// Status absen di antrean HP (SYNC-09).
enum QueueStatus { pending, sending, rejected }

/// Satu absen di antrean lokal.
class QueuedEvent {
  QueuedEvent({
    required this.id,
    required this.userId,
    required this.kind,
    required this.eventType,
    required this.deviceTime,
    required this.title,
    required this.subtitle,
    required this.payload,
    this.status = QueueStatus.pending,
    this.rejectReason,
    this.lastAttemptAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id; // UUID dari HP (ATT-06)
  final String userId;
  final String kind; // 'self' | 'proxy'
  final String eventType; // 'clock_in' | 'clock_out'
  final DateTime deviceTime;
  final String title; // mis. "Absen Masuk"
  final String subtitle; // mis. "Blok A · dalam area (pratinjau)"
  final Map<String, dynamic> payload; // dikirim apa adanya ke server
  final QueueStatus status;
  final String? rejectReason;
  final DateTime? lastAttemptAt;
  final DateTime createdAt;

  bool get isOffline => payload['is_offline'] == true;
  bool get isClockIn => eventType == 'clock_in';

  Map<String, Object?> toRow() => {
    'id': id,
    'user_id': userId,
    'kind': kind,
    'event_type': eventType,
    'device_time': deviceTime.toIso8601String(),
    'title': title,
    'subtitle': subtitle,
    'payload': jsonEncode(payload),
    'status': status.name,
    'reject_reason': rejectReason,
    'last_attempt_at': lastAttemptAt?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  factory QueuedEvent.fromRow(Map<String, Object?> r) => QueuedEvent(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    kind: r['kind'] as String,
    eventType: r['event_type'] as String,
    deviceTime: DateTime.parse(r['device_time'] as String),
    title: r['title'] as String,
    subtitle: r['subtitle'] as String,
    payload: jsonDecode(r['payload'] as String) as Map<String, dynamic>,
    status: QueueStatus.values.byName(r['status'] as String),
    rejectReason: r['reject_reason'] as String?,
    lastAttemptAt: r['last_attempt_at'] == null
        ? null
        : DateTime.parse(r['last_attempt_at'] as String),
    createdAt: DateTime.parse(r['created_at'] as String),
  );
}

/// Akses tabel `attendance_queue`.
///
/// Aturan penting (PRD 6 Keandalan): absen disimpan di sini SEBELUM dikirim
/// dan baru dihapus SETELAH server mengonfirmasi.
class AttendanceQueue {
  /// Bertambah setiap isi antrean berubah, agar layar ikut diperbarui.
  static final changes = ValueNotifier<int>(0);

  static void _notify() => changes.value++;

  static Future<void> add(QueuedEvent event) async {
    final db = await LocalDb.instance;
    await db.insert('attendance_queue', event.toRow());
    _notify();
  }

  /// Semua absen milik [userId], urut dari waktu kejadian (SYNC-03).
  static Future<List<QueuedEvent>> all(String userId) async {
    final db = await LocalDb.instance;
    final rows = await db.query(
      'attendance_queue',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'device_time ASC',
    );
    return rows.map(QueuedEvent.fromRow).toList();
  }

  /// Jumlah absen yang belum terkirim (menunggu/mengirim) milik [userId].
  static Future<int> unsentCount(String userId) async {
    final items = await all(userId);
    return items.where((e) => e.status != QueueStatus.rejected).length;
  }

  static Future<void> setStatus(
    String id,
    QueueStatus status, {
    String? rejectReason,
  }) async {
    final db = await LocalDb.instance;
    await db.update(
      'attendance_queue',
      {
        'status': status.name,
        'reject_reason': rejectReason,
        'last_attempt_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _notify();
  }

  /// Hapus absen — HANYA dipanggil setelah server menerima absen.
  static Future<void> remove(String id) async {
    final db = await LocalDb.instance;
    await db.delete('attendance_queue', where: 'id = ?', whereArgs: [id]);
    _notify();
  }
}

/// Isi antrean milik pengguna yang login. Otomatis dimuat ulang saat
/// antrean berubah.
final queueProvider = FutureProvider<List<QueuedEvent>>((ref) async {
  void listener() => ref.invalidateSelf();
  AttendanceQueue.changes.addListener(listener);
  ref.onDispose(() => AttendanceQueue.changes.removeListener(listener));

  final userId = await TokenStorage.readUserId();
  if (userId == null) return [];
  return AttendanceQueue.all(userId);
});
