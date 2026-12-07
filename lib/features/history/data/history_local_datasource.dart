import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:skinsense/features/history/domain/entities/history_record.dart';
import 'package:sqflite/sqflite.dart';

class HistoryLocalDataSource {
  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'skinsense_v2.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) => db.execute(
        'CREATE TABLE history ('
        'id TEXT PRIMARY KEY, '
        'user_id TEXT NOT NULL, '
        'created_at INTEGER NOT NULL, '
        'payload TEXT NOT NULL)',
      ),
    );
    return _db!;
  }

  Future<void> insert(HistoryRecord record, {required String userId}) async {
    final db = await _database;
    await db.insert(
      'history',
      {
        'id': record.id,
        'user_id': userId,
        'created_at': record.createdAt.millisecondsSinceEpoch,
        'payload': jsonEncode(record.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HistoryRecord>> getAll({required String userId}) async {
    if (userId.isEmpty) return [];
    final db = await _database;
    final rows = await db.query(
      'history',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    final result = <HistoryRecord>[];
    for (final row in rows) {
      try {
        result.add(HistoryRecord.fromJson(
            jsonDecode(row['payload'] as String) as Map<String, dynamic>));
      } catch (_) {}
    }
    return result;
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete('history', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clear({required String userId}) async {
    final db = await _database;
    await db.delete('history', where: 'user_id = ?', whereArgs: [userId]);
  }
}
