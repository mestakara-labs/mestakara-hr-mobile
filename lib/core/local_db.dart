import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Database SQLite di HP. Isinya hanya dua tabel:
///
/// 1. `attendance_queue` — antrean absen yang belum dikonfirmasi server
///    (SYNC-01). Baris dihapus HANYA setelah server menerima absen.
/// 2. `cache` — salinan jawaban API terakhir (jadwal, lokasi kerja,
///    daftar bawahan, profil) agar aplikasi tetap bisa dipakai offline.
///
/// Untuk menambah kolom: naikkan [_version] lalu tulis ALTER TABLE di
/// [_onUpgrade].
class LocalDb {
  static const _version = 1;
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'mestakara_hr.db');
    return _db = await openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE attendance_queue (
        id TEXT PRIMARY KEY,          -- UUID absen (ATT-06)
        user_id TEXT NOT NULL,        -- akun yang membuat absen (SYNC-08)
        kind TEXT NOT NULL,           -- 'self' | 'proxy'
        event_type TEXT NOT NULL,     -- 'clock_in' | 'clock_out'
        device_time TEXT NOT NULL,    -- jam HP saat absen (ISO 8601)
        title TEXT NOT NULL,          -- teks tampilan, mis. "Absen Masuk"
        subtitle TEXT NOT NULL,       -- teks tampilan, mis. "Blok A · dalam area"
        payload TEXT NOT NULL,        -- JSON yang dikirim ke server
        status TEXT NOT NULL,         -- 'pending' | 'sending' | 'rejected'
        reject_reason TEXT,
        last_attempt_at TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE cache (
        key TEXT PRIMARY KEY,
        json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    // Contoh: if (oldV < 2) await db.execute('ALTER TABLE ... ADD COLUMN ...');
  }

  // ------------------------------------------------------- attendance_queue

  /// Jumlah absen di HP yang belum terkirim (semua akun), untuk header
  /// `X-Pending-Events`. Aturannya sama dengan `unsentOf()` di
  /// features/attendance/domain: yang ditolak server tidak dihitung.
  static Future<int> countUnsentAttendance() async {
    final db = await instance;
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS n FROM attendance_queue WHERE status != 'rejected'",
    );
    return (rows.first['n'] as int?) ?? 0;
  }

  // ---------------------------------------------------------------- cache

  /// Simpan data JSON ke cache dengan kunci tertentu.
  static Future<void> saveCache(String key, Object? data) async {
    final db = await instance;
    await db.insert('cache', {
      'key': key,
      'json': jsonEncode(data),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Baca data cache. Mengembalikan null jika belum ada.
  static Future<dynamic> readCache(String key) async {
    final db = await instance;
    final rows = await db.query('cache', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['json'] as String);
  }

  static Future<void> clearCache() async {
    final db = await instance;
    await db.delete('cache');
  }
}

/// Pola "ambil dari API, simpan ke cache; jika offline pakai cache".
///
/// Contoh:
///   final json = await cachedFetch('today', () async {
///     final res = await _dio.get('/mobile/today');
///     return res.data['data'];
///   });
Future<dynamic> cachedFetch(String key, Future<dynamic> Function() fetch) async {
  try {
    final data = await fetch();
    await LocalDb.saveCache(key, data);
    return data;
  } catch (e) {
    final cached = await LocalDb.readCache(key);
    if (cached != null) return cached;
    rethrow;
  }
}
