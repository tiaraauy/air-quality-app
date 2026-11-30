/// Data kualitas udara satu kota hasil endpoint WAQI `/feed/{city}/`.
///
/// Semua field selain [aqi] dan [cityName] boleh null karena tiap stasiun
/// WAQI tidak selalu mengirim data yang sama (misal: ada yang tanpa O3).
class AirQuality {
  const AirQuality({
    required this.aqi,
    required this.cityName,
    this.stationId,
    this.dominantPollutant,
    this.updatedAt,
    this.pm25,
    this.pm10,
    this.o3,
    this.no2,
    this.temperature,
    this.humidity,
    this.wind,
  });

  final int aqi;
  final String cityName;
  final int? stationId;
  final String? dominantPollutant;
  final DateTime? updatedAt;

  // Polutan (nilai indeks dari WAQI)
  final double? pm25;
  final double? pm10;
  final double? o3;
  final double? no2;

  // Cuaca
  final double? temperature; // °C
  final double? humidity; // %
  final double? wind; // m/s

  /// Parsing aman: [json] adalah isi field `data` dari respons WAQI.
  /// Kalau AQI tidak valid (misal "-"), lempar [FormatException].
  factory AirQuality.fromJson(Map<String, dynamic> json) {
    final aqi = _toDouble(json['aqi']);
    if (aqi == null) {
      throw const FormatException('Nilai AQI tidak tersedia untuk kota ini.');
    }

    final city = _asMap(json['city']);
    final time = _asMap(json['time']);
    final iaqi = _asMap(json['iaqi']);

    // Struktur iaqi: { "pm25": { "v": 87 }, "t": { "v": 28.5 }, ... }
    double? read(String key) => _toDouble(_asMap(iaqi[key])['v']);

    return AirQuality(
      aqi: aqi.round(),
      cityName: (city['name'] as String?)?.trim().isNotEmpty == true
          ? (city['name'] as String).trim()
          : 'Lokasi tidak diketahui',
      stationId: _toDouble(json['idx'])?.toInt(),
      dominantPollutant: json['dominentpol'] as String?, // ejaan asli API
      updatedAt: _parseTime(time),
      pm25: read('pm25'),
      pm10: read('pm10'),
      o3: read('o3'),
      no2: read('no2'),
      temperature: read('t'),
      humidity: read('h'),
      wind: read('w'),
    );
  }

  /// Format ISO ("2026-11-28T19:00:00+07:00") diutamakan, lalu fallback ke
  /// format "s" ("2026-11-28 19:00:00").
  static DateTime? _parseTime(Map<String, dynamic> time) {
    final iso = time['iso'];
    if (iso is String) {
      final parsed = DateTime.tryParse(iso);
      if (parsed != null) return parsed.toLocal();
    }
    final s = time['s'];
    if (s is String) return DateTime.tryParse(s);
    return null;
  }
}

/// Satu saran kota dari endpoint `/search/?keyword=...`.
class CitySuggestion {
  const CitySuggestion({required this.uid, required this.name, this.aqi});

  final int uid;
  final String name;
  final int? aqi;

  /// Mengembalikan null jika data tidak lengkap, supaya bisa dilewati.
  static CitySuggestion? tryFromJson(Map<String, dynamic> json) {
    final uid = _toDouble(json['uid'])?.toInt();
    final name = _asMap(json['station'])['name'];
    if (uid == null || name is! String || name.trim().isEmpty) return null;
    return CitySuggestion(
      uid: uid,
      name: name.trim(),
      aqi: _toDouble(json['aqi'])?.round(),
    );
  }
}

// ---------- Helper parsing aman ----------

/// Menerima int, double, atau String angka. Selain itu -> null.
/// (WAQI kadang mengirim AQI sebagai "-" atau "55" dalam bentuk string.)
double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const {};
