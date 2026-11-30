# Ringkasan Alur Kode: Air Quality Checker

Catatan untuk presentasi. Setiap bagian menunjuk ke file dan baris kode yang
bisa dibuka saat menjelaskan.

---

## 1. Gambaran besar (arsitektur)

```
 UI (widgets/, screens/)          Logika (services/)            Data
 ┌──────────────────────┐        ┌────────────────────┐
 │ HomeScreen           │ ─────► │ WaqiService        │ ─HTTP─► api.waqi.info
 │  (StatefulWidget +   │        ├────────────────────┤
 │   FutureBuilder)     │ ─────► │ StorageService     │ ──────► SharedPreferences
 │                      │        ├────────────────────┤
 │                      │ ─────► │ HistoryService     │ ──────► SQLite (history.db)
 └──────────────────────┘        └────────────────────┘
           ▲                               │
           └──────── model AirQuality ◄────┘  (models/air_quality.dart)
```

Poin yang bisa disampaikan:
- **UI tidak memanggil HTTP atau database secara langsung.** UI hanya
  memanggil method service, lalu menerima model atau exception.
- State management hanya memakai **StatefulWidget + setState**, sesuai materi kuliah.
- Tema terpusat di `AppTheme` (`lib/core/theme.dart`), dan kartu kaca
  dibuat sekali di `GlassCard` lalu dipakai ulang di mana-mana.

---

## 2. Persyaratan 1: REST API (WAQI)

File: `lib/services/waqi_service.dart`

| Endpoint | Method di kode | Baris |
|---|---|---|
| `GET /feed/{city}/?token=…` | `fetchByCity(city)` | 52 |
| `GET /search/?token=…&keyword=…` | `searchCities(keyword)` | 67 |

Semua request lewat **satu pintu**, yaitu `_get()` (baris 101), yang:
1. Mengecek token tidak kosong. Token dibaca dari
   `String.fromEnvironment('WAQI_TOKEN')` di `lib/core/constants.dart`,
   **tidak di-hardcode**.
2. Mengirim request dengan **timeout 10 detik**.
3. Menerjemahkan semua kegagalan menjadi `WaqiException` berpesan Indonesia:

| Kondisi | Ditangkap di | Jenis error |
|---|---|---|
| Server lebih dari 10 detik | `on TimeoutException` (118) | `timeout` |
| Tidak ada internet | `on SocketException` (123) | `noInternet` |
| Gagal SSL (WiFi publik, jam HP salah) | `on TlsException` (128) | `noInternet` |
| Terlalu banyak request | `statusCode == 429` (148) | `server` |
| Token salah | body `"Invalid key"` (182) | `invalidToken` |
| Kota tidak ada | body `"Unknown station"` (194) | `cityNotFound` |

> **Penting:** WAQI selalu membalas HTTP 200, bahkan saat error. Status error
> ada di dalam body JSON (`"status": "error"`), sehingga dicek di baris 180.

**Parsing aman null.** `AirQuality.fromJson` (`lib/models/air_quality.dart:40`):
- Helper `_toDouble` (baris 110) menerima angka maupun teks (`"55"`).
  Nilai `"-"` atau null menjadi `null`, sehingga aplikasi tidak crash.
- Polutan yang tidak dikirim API menjadi `null`, dan
  `PollutantTile.listFor` (`lib/widgets/pollutant_tile.dart:24`) **hanya
  membuat tile untuk data yang ada**.

---

## 3. Persyaratan 2: Asynchronous UI dengan FutureBuilder

File: `lib/screens/home_screen.dart`

### Aturan utama: Future TIDAK dibuat di dalam `build()`
`build()` bisa dipanggil berkali-kali. Kalau future dibuat di sana, API akan
terpanggil berulang-ulang. Karena itu future disimpan sebagai state
`_future` dan hanya diganti di dua tempat:

- `initState()` (baris 52), saat aplikasi dibuka.
- `_load()` (baris 94), saat cari kota, pilih saran, tap riwayat, atau "Coba lagi".

```dart
void _load(Future<AirQuality> Function() request) {
  _lastRequest = request;          // disimpan untuk tombol "Coba lagi"
  setState(() {
    _future = request()..ignore(); // FutureBuilder otomatis kembali ke loading
  });
}
```

### Tiga state: `_buildState()` (baris 221)

| State | Kondisi | Widget |
|---|---|---|
| **Loading** | `connectionState != done` | `LoadingView`, skeleton kaca berkilau |
| **Error** | `snapshot.hasError` | `ErrorView`: ikon + pesan + tombol **Coba lagi** |
| **Sukses** | selain itu | `AqiCard` + `HealthTipCard` + grid `PollutantTile` |

- **Tombol "Coba lagi"** memanggil `_retry()`, yang mengulang `_lastRequest`
  (request terakhir, apa pun jenisnya).
- **Pull-to-refresh** (`_refresh`, baris 137): data lama tetap tampil
  selama memuat, karena FutureBuilder menyimpan data sebelumnya. Layar tidak
  berkedip ke skeleton.
- Perpindahan antar state dianimasikan dengan `AnimatedSwitcher`. Angka AQI
  menghitung naik dengan `TweenAnimationBuilder` (`aqi_card.dart:73`).

> **Catatan dua bug yang ditemukan lewat test (bagus untuk diceritakan):**
> 1. `setState(() => _future = …)` dengan **arrow** mengembalikan Future dari
>    setState, dan Flutter menolaknya. Solusinya memakai blok `{ }`.
> 2. Error yang datang sangat cepat dianggap "unhandled", karena FutureBuilder
>    baru mendengarkan di frame berikutnya. Solusinya `..ignore()`.

---

## 4. Persyaratan 3: Local storage

### a. SharedPreferences: kota terakhir
File: `lib/services/storage_service.dart`

- Key `last_city` (baris 6). `loadLastCity()` (10) dan `saveLastCity()` (20).

Alurnya di `home_screen.dart`:

```
App dibuka → _loadInitial() (74)
              ├─ baca last_city dari SharedPreferences
              └─ kosong? pakai "jakarta"
           → _fetchAndSave(query) (82)
              ├─ panggil API
              └─ BERHASIL → simpan ke SharedPreferences (+ riwayat)
                 GAGAL    → tidak disimpan (kota salah tidak ikut termuat lagi)
```

Membaca storage dan memanggil API ada dalam **satu future**, jadi
FutureBuilder tetap menampilkan loading sampai semuanya selesai.

### b. Bonus: SQLite riwayat pencarian (maks. 10)
File: `lib/services/history_service.dart`

```sql
CREATE TABLE history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  query TEXT NOT NULL UNIQUE,      -- "jakarta" atau "@13654"
  label TEXT NOT NULL,             -- teks di chip
  searched_at INTEGER NOT NULL     -- untuk urutan terbaru
)
```

- `add()` (baris 60) menjalankan dua langkah dalam **satu transaksi**:
  1. `INSERT … ConflictAlgorithm.replace`: kota yang sama tidak dobel, tapi
     waktunya diperbarui sehingga naik ke atas.
  2. `DELETE … WHERE id NOT IN (… LIMIT 10)`: sisakan 10 terbaru.
- `getAll()` (baris 44) mengurutkan `searched_at DESC`.
- Ditampilkan sebagai chip kaca (`widgets/history_chips.dart`). Tap chip
  langsung memuat kota itu.

---

## 5. Fitur UI pendukung

| Fitur | File | Penjelasan singkat |
|---|---|---|
| Efek kaca | `widgets/glass_card.dart` | `ClipRRect` → `BackdropFilter(blur 20)` → isi putih transparan + border tipis |
| Orb biru di latar | `widgets/glass_background.dart` | Tanpa sesuatu di belakangnya, blur kaca tidak terlihat |
| Kategori AQI | `core/aqi_utils.dart:60` | `fromAqi()`: 0–50 Baik, ≤100 Sedang, ≤150 Sensitif, ≤200 Tidak Sehat, ≤300 Sangat Tidak Sehat, >300 Berbahaya |
| Saran kota | `widgets/search_bar.dart:39` | **Debounce 400 ms**: API baru dipanggil setelah user berhenti mengetik |

---

## 6. Pengujian

```bash
flutter analyze   # No issues found
flutter test      # 22 test lolos (3 live test butuh token)
```

- Test memakai **API tiruan** (`MockClient`), jadi semua skenario error
  bisa diuji tanpa internet: timeout, tidak ada koneksi, token salah, kota tidak ada.
- Uji langsung ke API: Jakarta (AQI 106) dan Maros (AQI 75) berhasil,
  sedangkan Makassar menghasilkan "kota tidak ditemukan".

---

## 7. Pertanyaan yang mungkin muncul

**Kenapa Makassar tidak ditemukan?**
WAQI memang tidak punya stasiun bernama Makassar. Stasiun terdekat adalah
Maros, sekitar 20 km. Pengguna bisa memilihnya dari daftar saran.

**Kenapa tidak otomatis mengambil hasil pencarian teratas?**
Hasil teratas bisa dari negara lain. Contohnya, "surabaya" menghasilkan
stasiun di Yishui, Tiongkok, karena nama lokalnya 泗水. Lebih aman
pengguna memilih sendiri dari daftar.

**Kenapa angka PM2.5 sama dengan AQI?**
WAQI mengirim nilai polutan dalam bentuk **indeks AQI per polutan**, bukan
µg/m³. AQI keseluruhan adalah indeks polutan yang paling tinggi (polutan
dominan), dan di Jakarta polutan dominannya PM2.5.

**Di mana token disimpan?**
Token tidak disimpan di kode. Token diberikan saat build lewat
`--dart-define=WAQI_TOKEN=…` dan dibaca dengan `String.fromEnvironment`.
