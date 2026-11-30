import 'dart:convert';
import 'dart:io';

import 'package:cuaca_app/core/aqi_utils.dart';
import 'package:cuaca_app/services/waqi_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Uji service & model memakai respons tiruan berbentuk persis seperti WAQI,
/// sehingga bisa dijalankan tanpa token dan tanpa internet.
void main() {
  WaqiService serviceWith(http.Response Function(Uri uri) handler) =>
      WaqiService(
        token: 'test-token',
        client: MockClient((req) async => handler(req.url)),
      );

  http.Response ok(Object data) =>
      http.Response(jsonEncode({'status': 'ok', 'data': data}), 200);

  http.Response err(String msg) =>
      http.Response(jsonEncode({'status': 'error', 'data': msg}), 200);

  test('feed jakarta diparsing lengkap', () async {
    final service = serviceWith((uri) {
      expect(uri.path, '/feed/jakarta/');
      expect(uri.queryParameters['token'], 'test-token');
      return ok({
        'aqi': 87,
        'idx': 8294,
        'dominentpol': 'pm25',
        'city': {'name': 'Jakarta Central (US Consulate), Indonesia'},
        'iaqi': {
          'pm25': {'v': 87},
          'pm10': {'v': 41},
          't': {'v': 29.4},
          'h': {'v': 74},
          'w': {'v': 2.1},
        },
        'time': {
          's': '2026-11-28 19:00:00',
          'iso': '2026-11-28T19:00:00+07:00',
        },
      });
    });

    final aq = await service.fetchByCity('jakarta');
    expect(aq.aqi, 87);
    expect(aq.cityName, startsWith('Jakarta'));
    expect(aq.pm25, 87);
    expect(aq.o3, isNull); // tidak dikirim API -> null, tidak crash
    expect(aq.temperature, 29.4);
    expect(aq.updatedAt, isNotNull);
    expect(AqiCategory.fromAqi(aq.aqi), AqiCategory.moderate);
  });

  test('search: data rusak dilewati, AQI string diparsing', () async {
    final service = serviceWith((uri) {
      expect(uri.path, '/search/');
      expect(uri.queryParameters['keyword'], 'maros');
      return ok([
        {'uid': 'x'}, // data rusak -> dilewati
        {
          'uid': 13654,
          'aqi': '55',
          'station': {'name': 'Maros, Indonesia'},
        },
      ]);
    });

    final results = await service.searchCities('maros');
    expect(results, hasLength(1));
    expect(results.first.uid, 13654);
    expect(results.first.aqi, 55);
  });

  test('query stasiun "@uid" memakai /feed/@uid/', () async {
    final service = serviceWith((uri) {
      expect(uri.path, '/feed/@13654/');
      return ok({
        'aqi': '55',
        'city': {'name': 'Maros, Indonesia'},
        'iaqi': {},
        'time': {},
      });
    });

    final aq = await service.fetchByCity(WaqiService.stationQuery(13654));
    expect(aq.aqi, 55);
    expect(aq.cityName, 'Maros, Indonesia');
    expect(aq.updatedAt, isNull);
  });

  test('Unknown station -> cityNotFound tanpa memanggil /search', () async {
    final service = serviceWith((uri) {
      expect(uri.path, isNot('/search/'));
      return err('Unknown station');
    });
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
  });

  test('AQI "-" dianggap data tidak tersedia', () async {
    final service = serviceWith((_) => ok({'aqi': '-', 'city': {}}));
    await expectLater(
      service.fetchByCity('x'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.cityNotFound,
        ),
      ),
    );
  });

  test('token salah -> invalidToken', () async {
    final service = serviceWith((_) => err('Invalid key'));
    await expectLater(
      service.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.invalidToken,
        ),
      ),
    );
  });

  test('tidak ada internet -> noInternet', () async {
    final service = WaqiService(
      token: 't',
      client: MockClient((_) async => throw const SocketException('offline')),
    );
    await expectLater(
      service.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.noInternet,
        ),
      ),
    );
  });

  test('gagal SSL/handshake -> noInternet', () async {
    final service = WaqiService(
      token: 't',
      client: MockClient((_) async => throw const HandshakeException('x')),
    );
    await expectLater(
      service.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.noInternet,
        ),
      ),
    );
  });

  test('HTTP 429 & "Over quota" -> server dengan pesan jelas', () async {
    final s429 = serviceWith((_) => http.Response('', 429));
    await expectLater(
      s429.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.message,
          'message',
          contains('Terlalu banyak'),
        ),
      ),
    );
    final quota = serviceWith((_) => err('Over quota'));
    await expectLater(
      quota.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.message,
          'message',
          contains('Kuota'),
        ),
      ),
    );
  });

  test('token kosong -> missingToken tanpa request', () async {
    final service = WaqiService(
      token: '',
      client: MockClient((_) async => fail('tidak boleh request')),
    );
    await expectLater(
      service.fetchByCity('jakarta'),
      throwsA(
        isA<WaqiException>().having(
          (e) => e.type,
          'type',
          WaqiErrorType.missingToken,
        ),
      ),
    );
  });

  test('kategori AQI sesuai batas EPA', () {
    expect(AqiCategory.fromAqi(50), AqiCategory.good);
    expect(AqiCategory.fromAqi(51), AqiCategory.moderate);
    expect(AqiCategory.fromAqi(150), AqiCategory.sensitive);
    expect(AqiCategory.fromAqi(200), AqiCategory.unhealthy);
    expect(AqiCategory.fromAqi(300), AqiCategory.veryUnhealthy);
    expect(AqiCategory.fromAqi(301), AqiCategory.hazardous);
  });
}
