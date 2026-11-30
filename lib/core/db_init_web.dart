import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web: SQLite versi WebAssembly (data disimpan di IndexedDB browser).
/// Butuh file web/sqlite3.wasm & web/sqflite_sw.js, dibuat dengan:
///   dart run sqflite_common_ffi_web:setup
void initDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}
