# Air Quality Checker

Aplikasi Flutter untuk mengecek kualitas udara (AQI) sebuah kota secara
real-time memakai REST API [WAQI](https://aqicn.org/api/). Tampilan bergaya
glassmorphism dengan tema navy, dan semua teks dalam Bahasa Indonesia.

## Fitur

- Cari kota lewat search bar, dengan saran stasiun dari `/search`.
- Kartu utama: angka AQI, kategori (Baik … Berbahaya), nama stasiun, waktu update.
- Kartu detail: PM2.5, PM10, O₃, NO₂, suhu, kelembapan, angin (hanya yang tersedia).
- Tips kesehatan sesuai kategori AQI.
- Tiga state lewat `FutureBuilder`: loading (skeleton), sukses, dan error dengan tombol **Coba lagi**.
- Pull-to-refresh.
- Kota terakhir disimpan di **SharedPreferences** dan otomatis dimuat saat app dibuka.
- Riwayat pencarian (maks. 10) disimpan di **SQLite** dan tampil sebagai chip.

## Prasyarat

- Flutter SDK (dikembangkan dengan Flutter 3.47, Dart 3.13).
- Token WAQI gratis dari <https://aqicn.org/data-platform/token>.
- **Windows:** aktifkan *Developer Mode* (`start ms-settings:developers`).
  Build dengan plugin membutuhkan symlink.

## Menjalankan aplikasi

Token **tidak** disimpan di kode. Token diberikan saat menjalankan aplikasi:

```bash
flutter pub get
flutter run --dart-define=WAQI_TOKEN=token_kamu
```

Build APK:

```bash
flutter build apk --dart-define=WAQI_TOKEN=token_kamu
```

Tanpa `--dart-define`, aplikasi tetap berjalan tetapi menampilkan pesan
"Masalah token API".

> Jangan commit token ke repository dan jangan menuliskannya di file mana pun.

## Menjalankan test

```bash
flutter analyze
flutter test                      # test tiruan, tanpa internet & tanpa token
flutter test test/waqi_live_test.dart --dart-define=WAQI_TOKEN=token_kamu   # uji langsung ke API
```

| File test | Isi |
|---|---|
| `waqi_service_test.dart` | Parsing JSON & semua jenis error (respons API tiruan) |
| `home_screen_test.dart` | 3 state FutureBuilder, pencarian, SharedPreferences, pull-to-refresh, riwayat |
| `history_service_test.dart` | Query SQL riwayat dengan SQLite sungguhan (lewat `sqflite_common_ffi`) |
| `waqi_live_test.dart` | Jakarta & Maros berhasil, Makassar → "kota tidak ditemukan" (di-skip tanpa token) |

## Struktur folder

```
lib/
  main.dart                 MaterialApp + tema
  core/
    theme.dart              AppTheme: warna, radius, text style, glow
    constants.dart          host API, token, timeout, kota default
    aqi_utils.dart          AqiCategory: label, warna, tips per kategori
  models/
    air_quality.dart        AirQuality & CitySuggestion (fromJson aman null)
    search_history.dart     Satu baris riwayat SQLite
  services/
    waqi_service.dart       HTTP ke WAQI + timeout + WaqiException
    storage_service.dart    SharedPreferences (kota terakhir)
    history_service.dart    SQLite (riwayat, maks. 10)
  screens/
    home_screen.dart        StatefulWidget + FutureBuilder
  widgets/                  GlassCard, GlassBackground, AqiCard, PollutantTile,
                            GlassSearchBar, HistoryChips, HealthTipCard,
                            LoadingView, ErrorView
```

## Catatan tentang data WAQI

- Nilai PM2.5, PM10, O₃, dan NO₂ dari WAQI adalah **indeks AQI per polutan**,
  bukan konsentrasi µg/m³.
- Tidak semua kota punya stasiun. Contohnya, `makassar` tidak ditemukan.
  Ketik sebagian nama kota lalu pilih stasiun dari daftar saran
  (misalnya "Maros, Indonesia").
