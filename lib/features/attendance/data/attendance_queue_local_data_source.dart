import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/local_db.dart';
import '../../../core/token_storage.dart';
import '../domain/attendance_entities.dart';
import 'attendance_mapper.dart';

/// Akses tabel `attendance_queue` di SQLite (LocalDb) dan sesi di HP.
///
/// Aturan penting (PRD 6 Keandalan): absen disimpan di sini SEBELUM dikirim
/// dan baru dihapus SETELAH server mengonfirmasi.
///
/// Boleh melempar exception; diterjemahkan menjadi Failure oleh
/// AttendanceQueueRepositoryImpl.
class AttendanceQueueLocalDataSource {
  /// [openDb] bisa diganti di tes dengan database palsu di memori.
  AttendanceQueueLocalDataSource({Future<Database> Function()? openDb})
    : _openDb = openDb ?? (() => LocalDb.instance);

  final Future<Database> Function() _openDb;

  static const _table = 'attendance_queue';

  /// Bertambah setiap isi antrean berubah, agar layar ikut diperbarui.
  /// Static: satu antrean untuk seluruh aplikasi, siapa pun yang mengubahnya
  /// (absen sendiri, absen bawahan, sinkronisasi).
  static final changes = ValueNotifier<int>(0);

  static void _notify() => changes.value++;

  Future<void> add(QueuedEvent event) async {
    final db = await _openDb();
    await db.insert(_table, queuedEventToRow(event));
    _notify();
  }

  /// Ganti baris dengan id yang sama dalam satu transaksi (hapus + simpan),
  /// sehingga absen tidak pernah hilang bila salah satu langkah gagal.
  Future<void> replace(QueuedEvent event) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.delete(_table, where: 'id = ?', whereArgs: [event.id]);
      await txn.insert(_table, queuedEventToRow(event));
    });
    _notify();
  }

  /// Semua absen milik [userId], urut dari waktu kejadian (SYNC-03).
  Future<List<QueuedEvent>> all(String userId) async {
    final db = await _openDb();
    final rows = await db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'device_time ASC',
    );
    return rows.map(queuedEventFromRow).toList();
  }

  Future<void> setStatus(String id, QueueStatus status, {String? rejectReason}) async {
    final db = await _openDb();
    await db.update(
      _table,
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
  Future<void> remove(String id) async {
    final db = await _openDb();
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    _notify();
  }

  /// Id pengguna terakhir yang login (SYNC-08).
  Future<String?> lastUserId() => TokenStorage.readUserId();

  /// Ada refresh token di HP?
  Future<bool> hasSession() async => await TokenStorage.readRefreshToken() != null;
}
