import 'package:flutter/material.dart';

import 'theme.dart';

/// Kategori AQI berdasarkan standar US EPA (dipakai juga oleh WAQI).
/// Setiap kategori menyimpan label, warna aksen, dan tips kesehatan.
enum AqiCategory {
  good(
    label: 'Baik',
    color: AppTheme.aqiGood,
    tip: 'Udara bersih. Waktu yang tepat untuk beraktivitas di luar ruangan.',
  ),
  moderate(
    label: 'Sedang',
    color: AppTheme.aqiModerate,
    tip:
        'Kualitas udara dapat diterima. Orang yang sangat sensitif sebaiknya '
        'mengurangi aktivitas berat di luar ruangan.',
  ),
  sensitive(
    label: 'Tidak Sehat bagi Kelompok Sensitif',
    color: AppTheme.aqiSensitive,
    tip:
        'Anak-anak, lansia, dan penderita asma atau penyakit jantung '
        'sebaiknya membatasi aktivitas lama di luar ruangan.',
  ),
  unhealthy(
    label: 'Tidak Sehat',
    color: AppTheme.aqiUnhealthy,
    tip:
        'Kurangi aktivitas di luar ruangan dan gunakan masker bila harus '
        'keluar. Tutup jendela rumah.',
  ),
  veryUnhealthy(
    label: 'Sangat Tidak Sehat',
    color: AppTheme.aqiVeryUnhealthy,
    tip:
        'Hindari aktivitas di luar ruangan. Gunakan masker N95 dan '
        'nyalakan penyaring udara bila ada.',
  ),
  hazardous(
    label: 'Berbahaya',
    color: AppTheme.aqiHazardous,
    tip:
        'Kondisi darurat kesehatan. Tetap di dalam ruangan dan ikuti '
        'arahan pihak berwenang.',
  );

  const AqiCategory({
    required this.label,
    required this.color,
    required this.tip,
  });

  final String label;
  final Color color;
  final String tip;

  /// Mengubah nilai AQI (0-500) menjadi kategori.
  static AqiCategory fromAqi(int aqi) {
    if (aqi <= 50) return good;
    if (aqi <= 100) return moderate;
    if (aqi <= 150) return sensitive;
    if (aqi <= 200) return unhealthy;
    if (aqi <= 300) return veryUnhealthy;
    return hazardous;
  }
}
