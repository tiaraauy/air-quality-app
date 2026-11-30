import 'package:cuaca_app/core/aqi_utils.dart';
import 'package:cuaca_app/core/constants.dart';
import 'package:cuaca_app/services/waqi_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uji LANGSUNG ke api.waqi.info (butuh internet + token).
/// Jalankan:  flutter test test/waqi_live_test.dart --dart-define=WAQI_TOKEN=xxx
/// Tanpa token, test ini otomatis di-skip.
void main() {
  const skip = AppConstants.waqiToken == ''
      ? 'WAQI_TOKEN belum diberikan'
      : null;
  final service = WaqiService();

  // Kota yang punya stasiun WAQI -> harus berhasil.
  for (final city in ['jakarta', 'maros']) {
    test('live: $city berhasil', () async {
      final aq = await service.fetchByCity(city);
      // ignore: avoid_print
      print(
        '$city -> ${aq.cityName} | AQI ${aq.aqi} '
        '(${AqiCategory.fromAqi(aq.aqi).label}) | PM2.5 ${aq.pm25} '
        '| suhu ${aq.temperature} | update ${aq.updatedAt}',
      );
      expect(aq.aqi, inInclusiveRange(0, 999));
    }, skip: skip);
  }

  // WAQI tidak punya stasiun di Makassar -> harus error "kota tidak ditemukan".
  test('live: makassar -> cityNotFound', () async {
    await expectLater(
      service.fetchByCity('makassar'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.cityNotFound,
        ),
      ),
    );
  }, skip: skip);
}
