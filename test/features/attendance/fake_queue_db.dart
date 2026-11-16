import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

/// Database palsu di memori untuk tabel `attendance_queue`.
///
/// Hanya mendukung pola query yang dipakai AttendanceQueueLocalDataSource:
/// `where: 'id = ?'` / `'user_id = ?'` dan `orderBy: 'device_time ASC'`.
/// Insert dengan id yang sudah ada gagal, seperti PRIMARY KEY di SQLite.
class FakeQueueDb extends Fake implements Database {
  final rows = <Map<String, Object?>>[];

  /// true → insert berikutnya melempar error (simulasi disk penuh dsb.).
  bool failNextInsert = false;

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async => _insert(rows, values);

  int _insert(List<Map<String, Object?>> target, Map<String, Object?> values) {
    if (failNextInsert) {
      failNextInsert = false;
      throw StateError('insert gagal');
    }
    if (target.any((r) => r['id'] == values['id'])) {
      throw StateError('UNIQUE constraint failed: attendance_queue.id');
    }
    target.add(Map.of(values));
    return target.length;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final result = rows.where((r) => _matches(r, where, whereArgs)).map(Map.of).toList();
    if (orderBy == 'device_time ASC') {
      result.sort((a, b) => (a['device_time'] as String).compareTo(b['device_time'] as String));
    }
    return result;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    var count = 0;
    for (final r in rows) {
      if (_matches(r, where, whereArgs)) {
        r.addAll(values);
        count++;
      }
    }
    return count;
  }

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async =>
      _delete(rows, where, whereArgs);

  int _delete(List<Map<String, Object?>> target, String? where, List<Object?>? whereArgs) {
    final before = target.length;
    target.removeWhere((r) => _matches(r, where, whereArgs));
    return before - target.length;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    // Kerjakan pada salinan; baru disalin balik bila semua langkah berhasil.
    final copy = rows.map(Map.of).toList();
    final result = await action(_FakeTxn(this, copy));
    rows
      ..clear()
      ..addAll(copy);
    return result;
  }

  static bool _matches(Map<String, Object?> r, String? where, List<Object?>? args) {
    if (where == null) return true;
    final column = where.replaceAll(' = ?', '').trim();
    return r[column] == args!.first;
  }
}

class _FakeTxn extends Fake implements Transaction {
  _FakeTxn(this._db, this._rows);

  final FakeQueueDb _db;
  final List<Map<String, Object?>> _rows;

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async => _db._insert(_rows, values);

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async =>
      _db._delete(_rows, where, whereArgs);
}
