import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan lokal sederhana memakai SharedPreferences (key-value).
/// Menyimpan "kota terakhir yang dicari" agar otomatis dimuat saat app dibuka.
class StorageService {
  static const _lastCityKey = 'last_city';

  /// Isi bisa nama kota ("jakarta") atau id stasiun WAQI ("@13654")
  /// bila user memilih dari daftar saran.
  Future<String?> loadLastCity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_lastCityKey);
      return (value == null || value.trim().isEmpty) ? null : value;
    } catch (_) {
      return null; // gagal baca storage -> pakai kota default saja
    }
  }

  Future<void> saveLastCity(String city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastCityKey, city);
    } catch (_) {
      // Gagal menyimpan tidak boleh mengganggu tampilan data.
    }
  }
}
