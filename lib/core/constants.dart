/// Konstanta aplikasi yang tidak berubah saat runtime.
class AppConstants {
  AppConstants._();

  static const String appName = 'Air Quality Checker';

  /// Base URL public API WAQI.
  static const String waqiHost = 'api.waqi.info';

  /// Token dibaca saat build lewat:
  ///   flutter run --dart-define=WAQI_TOKEN=token_kamu
  /// Sengaja TIDAK di-hardcode agar tidak ikut ter-commit.
  static const String waqiToken = String.fromEnvironment('WAQI_TOKEN');

  /// Batas waktu tunggu request HTTP.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// Kota utama default (Beranda) bila user belum memilih kota lain.
  static const String defaultCity = 'jakarta';
  static const String defaultCityLabel = 'Jakarta';
}
