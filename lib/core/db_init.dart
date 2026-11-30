// Menyiapkan SQLite sesuai platform sebelum app jalan.
//
// Paket `sqflite` bawaan hanya mendukung Android, iOS, dan macOS.
// Di Windows/Linux dipakai versi FFI, di Web dipakai versi WebAssembly.
// Tanpa ini, riwayat pencarian gagal tersimpan (diam-diam) di platform tsb.
//
// Import kondisional: `dart:ffi` tidak ada di Web, jadi file web dan
// file desktop/mobile dipisah.
export 'db_init_io.dart' if (dart.library.js_interop) 'db_init_web.dart';
