import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/air_quality.dart';

/// Jenis kesalahan agar UI bisa menampilkan pesan & ikon yang sesuai.
enum WaqiErrorType {
  missingToken,
  noInternet,
  timeout,
  cityNotFound,
  invalidToken,
  server,
}

/// Exception khusus dengan pesan ramah berbahasa Indonesia.
class WaqiException implements Exception {
  const WaqiException(this.type, this.message);

  final WaqiErrorType type;
  final String message;

  @override
  String toString() => message;
}

/// Service yang berkomunikasi dengan REST API WAQI.
/// Logika jaringan dipisahkan dari UI: layar cukup memanggil
/// [fetchByCity] / [searchCities] dan menerima model atau exception.
class WaqiService {
  WaqiService({http.Client? client, this.token = AppConstants.waqiToken})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String token;

  /// GET /feed/{city}/?token=TOKEN
  ///
  /// [city] juga boleh berupa id stasiun berformat "@uid" (contoh "@13654"),
  /// karena WAQI menerima format itu di path /feed/@uid/.
  ///
  /// Sengaja TIDAK ada fallback otomatis ke /search: hasil teratas search
  /// bisa berasal dari negara lain (contoh: "surabaya" -> stasiun di
  /// Tiongkok). Jika kota tidak ditemukan, pengguna memilih stasiun dari
  /// daftar saran (lihat [searchCities] + [fetchByStation]).
  // `async` agar error input kosong ikut masuk ke Future (ditangkap
  // FutureBuilder), bukan dilempar langsung saat fungsi dipanggil.
  Future<AirQuality> fetchByCity(String city) async {
    final query = city.trim();
    if (query.isEmpty) {
      throw const WaqiException(
        WaqiErrorType.cityNotFound,
        'Masukkan nama kota terlebih dahulu.',
      );
    }
    return _fetchFeed(query);
  }

  /// Kunci query untuk stasiun hasil saran: "@uid".
  static String stationQuery(int uid) => '@$uid';

  /// GET /search/?token=TOKEN&keyword=...
  Future<List<CitySuggestion>> searchCities(String keyword) async {
    final query = keyword.trim();
    if (query.isEmpty) return const [];

    final data = await _get('/search/', {'keyword': query});
    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(CitySuggestion.tryFromJson)
        .whereType<CitySuggestion>()
        .toList();
  }

  Future<AirQuality> _fetchFeed(String cityOrStation) async {
    // Tidak perlu encode manual: Uri.https sudah meng-encode path
    // (spasi -> %20). Encode manual malah membuat encode ganda.
    final data = await _get('/feed/$cityOrStation/', const {});
    if (data is! Map<String, dynamic>) {
      throw const WaqiException(
        WaqiErrorType.server,
        'Format data dari server tidak dikenali.',
      );
    }
    try {
      return AirQuality.fromJson(data);
    } on FormatException catch (e) {
      throw WaqiException(WaqiErrorType.cityNotFound, e.message);
    }
  }

  /// Satu pintu untuk semua request: menambahkan token, timeout,
  /// lalu menerjemahkan semua kegagalan menjadi [WaqiException].
  /// Mengembalikan isi field `data` dari respons jika status "ok".
  Future<Object?> _get(String path, Map<String, String> params) async {
    if (token.isEmpty) {
      throw const WaqiException(
        WaqiErrorType.missingToken,
        'Token API belum diatur. Jalankan aplikasi dengan '
        '--dart-define=WAQI_TOKEN=token_kamu.',
      );
    }

    final uri = Uri.https(AppConstants.waqiHost, path, {
      ...params,
      'token': token,
    });

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw const WaqiException(
        WaqiErrorType.timeout,
        'Server terlalu lama merespons. Coba lagi sebentar lagi.',
      );
    } on SocketException {
      throw const WaqiException(
        WaqiErrorType.noInternet,
        'Tidak ada koneksi internet. Periksa jaringan kamu.',
      );
    } on TlsException {
      // Contoh: WiFi publik yang meminta login dulu (captive portal),
      // atau jam HP salah sehingga sertifikat dianggap tidak valid.
      throw const WaqiException(
        WaqiErrorType.noInternet,
        'Koneksi aman gagal dibuat. Pastikan jaringan tidak meminta login '
        'dan jam di HP sudah benar.',
      );
    } on HttpException {
      throw const WaqiException(
        WaqiErrorType.noInternet,
        'Koneksi terputus saat mengambil data. Coba lagi.',
      );
    } on http.ClientException {
      throw const WaqiException(
        WaqiErrorType.noInternet,
        'Gagal terhubung ke server. Periksa koneksi internet kamu.',
      );
    }

    if (response.statusCode == 429) {
      throw const WaqiException(
        WaqiErrorType.server,
        'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
      );
    }
    if (response.statusCode != 200) {
      throw WaqiException(
        WaqiErrorType.server,
        'Server sedang bermasalah (kode ${response.statusCode}).',
      );
    }

    final Object? body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      throw const WaqiException(
        WaqiErrorType.server,
        'Respons server tidak valid.',
      );
    }

    if (body is! Map<String, dynamic>) {
      throw const WaqiException(
        WaqiErrorType.server,
        'Respons server tidak valid.',
      );
    }

    // WAQI selalu mengembalikan HTTP 200; status error ada di body:
    // { "status": "error", "data": "Unknown station" | "Invalid key" }
    if (body['status'] != 'ok') {
      final reason = body['data']?.toString().toLowerCase() ?? '';
      if (reason.contains('invalid key')) {
        throw const WaqiException(
          WaqiErrorType.invalidToken,
          'Token API tidak valid. Periksa kembali WAQI_TOKEN kamu.',
        );
      }
      if (reason.contains('over quota')) {
        throw const WaqiException(
          WaqiErrorType.server,
          'Kuota API habis untuk sementara. Coba lagi beberapa saat lagi.',
        );
      }
      if (reason.contains('unknown station')) {
        throw const WaqiException(
          WaqiErrorType.cityNotFound,
          'Belum ada stasiun pemantau dengan nama itu. Ketik sebagian nama '
          'kota lalu pilih dari daftar saran, atau coba kota terdekat.',
        );
      }
      throw WaqiException(
        WaqiErrorType.server,
        'Terjadi kesalahan dari server: ${body['data']}',
      );
    }

    return body['data'];
  }

  /// Tutup koneksi saat service tidak dipakai lagi.
  void dispose() => _client.close();
}
