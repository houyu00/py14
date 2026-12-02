import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 本地缓存：
///  - cache：接口 JSON 原样落盘，断网时先读它
///  - pending：离线打卡等动作，联网后补发
class LocalDb {
  LocalDb._(this._db);
  final Database _db;

  static LocalDb? _instance;

  static Future<LocalDb> open() async {
    if (_instance != null) return _instance!;
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dir = await databaseFactory.getDatabasesPath();
    final db = await databaseFactory.openDatabase(
      p.join(dir, 'py14.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('CREATE TABLE cache(key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at INTEGER NOT NULL)');
          await db.execute(
              'CREATE TABLE pending(id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, payload TEXT NOT NULL, created_at INTEGER NOT NULL)');
        },
      ),
    );
    _instance = LocalDb._(db);
    return _instance!;
  }

  Future<void> put(String key, Object value) async {
    await _db.insert(
      'cache',
      {'key': key, 'value': jsonEncode(value), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Object?> get(String key) async {
    final rows = await _db.query('cache', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value'] as String);
  }

  Future<DateTime?> updatedAt(String key) async {
    final rows = await _db.query('cache', columns: ['updated_at'], where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return DateTime.fromMillisecondsSinceEpoch(rows.first['updated_at'] as int);
  }

  Future<void> remove(String key) async {
    await _db.delete('cache', where: 'key = ?', whereArgs: [key]);
  }

  Future<void> clearCache() async {
    await _db.delete('cache');
  }

  Future<void> addPending(String kind, Map<String, dynamic> payload) async {
    await _db.insert('pending', {
      'kind': kind,
      'payload': jsonEncode(payload),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, dynamic>>> pending() async {
    final rows = await _db.query('pending', orderBy: 'id ASC');
    return rows
        .map((r) => {
              'id': r['id'] as int,
              'kind': r['kind'] as String,
              'payload': (jsonDecode(r['payload'] as String) as Map).cast<String, dynamic>(),
            })
        .toList();
  }

  Future<void> removePending(int id) async {
    await _db.delete('pending', where: 'id = ?', whereArgs: [id]);
  }
}
