import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// Kota utama yang tampil di halaman Beranda.
class HomeCity {
  const HomeCity({required this.query, required this.label});

  /// Yang dikirim ke API: nama kota ("jakarta") atau id stasiun ("@13654").
  final String query;

  /// Nama yang ditampilkan, mis. "Jakarta".
  final String label;

  static const fallback = HomeCity(
    query: AppConstants.defaultCity,
    label: AppConstants.defaultCityLabel,
  );
}

/// Penyimpanan lokal sederhana memakai SharedPreferences (key-value).
/// Menyimpan kota utama pilihan user agar tetap ada saat app dibuka lagi.
class StorageService {
  static const _queryKey = 'home_city_query';
  static const _labelKey = 'home_city_label';

  /// Belum pernah diatur / gagal dibaca -> kota default (Jakarta).
  Future<HomeCity> loadHomeCity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final query = prefs.getString(_queryKey)?.trim() ?? '';
      final label = prefs.getString(_labelKey)?.trim() ?? '';
      if (query.isEmpty) return HomeCity.fallback;
      return HomeCity(query: query, label: label.isEmpty ? query : label);
    } catch (_) {
      return HomeCity.fallback;
    }
  }

  Future<void> saveHomeCity(HomeCity city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_queryKey, city.query);
      await prefs.setString(_labelKey, city.label);
    } catch (_) {
      // Gagal menyimpan tidak boleh mengganggu tampilan data.
    }
  }
}
