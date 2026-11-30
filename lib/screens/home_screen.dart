import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';
import '../models/search_history.dart';
import '../services/history_service.dart';
import '../services/storage_service.dart';
import '../services/waqi_service.dart';
import '../widgets/air_quality_view.dart';
import '../widgets/app_background.dart';
import '../widgets/history_chips.dart';
import '../widgets/search_bar.dart';
import 'city_screen.dart';

/// Beranda: selalu menampilkan KOTA UTAMA (default Jakarta).
///
/// Alur navigasi:
///   Beranda --(cari / pilih saran / tap riwayat)--> CityScreen
///   CityScreen --(tombol ← / back HP / "Kembali ke Beranda")--> Beranda
/// Jadi hasil pencarian (termasuk "kota tidak ditemukan") tidak pernah
/// menggantikan Beranda.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.service, this.storage, this.history});

  /// Bisa diganti versi palsu saat testing.
  final WaqiService? service;
  final StorageService? storage;
  final HistoryService? history;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final WaqiService _service = widget.service ?? WaqiService();
  late final StorageService _storage = widget.storage ?? StorageService();
  late final HistoryService _historyService =
      widget.history ?? HistoryService();

  /// null selama kota utama belum dibaca dari SharedPreferences.
  HomeCity? _homeCity;

  /// Riwayat pencarian (SQLite) yang ditampilkan sebagai chip.
  List<SearchHistory> _history = const [];

  @override
  void initState() {
    super.initState();
    _reloadHomeCity();
    _reloadHistory();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _reloadHomeCity() async {
    final city = await _storage.loadHomeCity();
    if (mounted) setState(() => _homeCity = city);
  }

  Future<void> _reloadHistory() async {
    final items = await _historyService.getAll();
    if (mounted) setState(() => _history = items);
  }

  /// Buka halaman kota, lalu saat kembali perbarui riwayat & kota utama
  /// (siapa tahu user menjadikan kota itu kota utama).
  Future<void> _openCity(HomeCity city) async {
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CityScreen(
          city: city,
          service: _service,
          storage: _storage,
          history: _historyService,
          isHomeCity: city.query == _homeCity?.query,
        ),
      ),
    );
    if (!mounted) return;
    _reloadHistory();
    _reloadHomeCity();
  }

  /// "jakarta" & "Jakarta " dianggap sama di riwayat (query di-lowercase),
  /// label dibuat rapi: "kota baru" -> "Kota Baru".
  void _searchCity(String text) {
    final query = text.trim().toLowerCase();
    final label = query
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
    _openCity(HomeCity(query: query, label: label));
  }

  /// Saran kota dimuat lewat id stasiun ("@uid") agar tepat sasaran.
  /// Label = bagian pertama nama stasiun ("Maros, Indonesia" -> "Maros").
  void _selectStation(CitySuggestion s) => _openCity(
    HomeCity(
      query: WaqiService.stationQuery(s.uid),
      label: s.name.split(',').first.trim(),
    ),
  );

  void _selectHistory(SearchHistory h) =>
      _openCity(HomeCity(query: h.query, label: h.label));

  @override
  Widget build(BuildContext context) {
    final home = _homeCity;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kualitas Udara',
                      style: AppTheme.title.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Data real-time dari WAQI',
                      style: AppTheme.body.copyWith(height: 1.2),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: AppSearchBar(
                  onSubmitted: _searchCity,
                  onSuggestionSelected: _selectStation,
                  fetchSuggestions: _service.searchCities,
                ),
              ),
              // Chip riwayat hanya muncul bila sudah ada riwayat.
              if (_history.isNotEmpty) ...[
                const _Label(
                  icon: Icons.history_rounded,
                  text: 'Pencarian terakhir',
                ),
                HistoryChips(items: _history, onTap: _selectHistory),
                const SizedBox(height: 12),
              ],
              if (home != null) ...[
                _Label(
                  icon: Icons.home_rounded,
                  text: 'Kota utama · ${home.label}',
                ),
                Expanded(
                  // Key = query kota utama: bila berganti, data dimuat ulang.
                  child: AirQualityLoader(
                    key: ValueKey(home.query),
                    load: () => _service.fetchByCity(home.query),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Label kecil di atas sebuah bagian Beranda.
class _Label extends StatelessWidget {
  const _Label({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppTheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
