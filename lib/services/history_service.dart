import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/search_history.dart';

/// Riwayat pencarian memakai SQLite (sqflite), maksimal [maxItems] item.
class HistoryService {
  /// [dbFactory] & [dbPath] hanya diisi saat testing (SQLite di memori).
  HistoryService({this.dbFactory, this.dbPath});

  static const int maxItems = 10;
  static const _table = 'history';

  final DatabaseFactory? dbFactory;
  final String? dbPath;
  Future<Database>? _db;

  /// Database dibuka sekali saja (lazy), lalu dipakai ulang.
  Future<Database> get _database => _db ??= _open();

  Future<Database> _open() async {
    final factory = dbFactory ?? databaseFactory;
    final path =
        dbPath ?? p.join(await factory.getDatabasesPath(), 'history.db');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        // Dibuat saat app pertama kali dijalankan.
        // `query` UNIQUE -> kota yang sama tidak tercatat dua kali.
        onCreate: (db, version) => db.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            query TEXT NOT NULL UNIQUE,
            label TEXT NOT NULL,
            searched_at INTEGER NOT NULL
          )
        '''),
      ),
    );
  }

  /// Riwayat terbaru di urutan pertama.
  Future<List<SearchHistory>> getAll() async {
    try {
      final db = await _database;
      final rows = await db.query(
        _table,
        orderBy: 'searched_at DESC',
        limit: maxItems,
      );
      return rows.map(SearchHistory.fromMap).toList();
    } catch (e) {
      debugPrint('HistoryService.getAll gagal: $e');
      return const []; // riwayat bersifat bonus: gagal -> kosong saja
    }
  }

  /// Simpan pencarian. Jika sudah ada, ia dipindah ke paling atas
  /// (REPLACE memperbarui waktunya). Lalu sisakan hanya 10 terbaru.
  Future<void> add(String query, String label) async {
    try {
      final db = await _database;
      await db.transaction((txn) async {
        await txn.insert(
          _table,
          SearchHistory(
            query: query,
            label: label,
            searchedAt: DateTime.now(),
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.rawDelete(
          'DELETE FROM $_table WHERE id NOT IN '
          '(SELECT id FROM $_table ORDER BY searched_at DESC, id DESC '
          'LIMIT ?)',
          [maxItems],
        );
      });
    } catch (e) {
      debugPrint('HistoryService.add gagal: $e');
      // Gagal menyimpan riwayat tidak boleh mengganggu tampilan data.
    }
  }
}
