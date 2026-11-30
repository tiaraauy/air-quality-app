import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Android/iOS/macOS: pakai sqflite bawaan (tidak perlu apa-apa).
/// Windows/Linux: pakai SQLite lewat FFI.
void initDatabaseFactory() {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}
