import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import '../models/search_history.dart';
import '../services/history_service.dart';
import '../services/storage_service.dart';
import '../services/waqi_service.dart';
import '../widgets/aqi_card.dart';
import '../widgets/error_view.dart';
import '../widgets/glass_background.dart';
import '../widgets/health_tip_card.dart';
import '../widgets/history_chips.dart';
import '../widgets/loading_view.dart';
import '../widgets/pollutant_tile.dart';
import '../widgets/search_bar.dart';

/// Layar utama. Memakai StatefulWidget + setState (tanpa state management
/// eksternal) dan FutureBuilder untuk 3 state: loading, error, sukses.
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

  /// Riwayat pencarian (SQLite) yang ditampilkan sebagai chip.
  List<SearchHistory> _history = const [];

  /// Future yang sedang ditampilkan FutureBuilder.
  /// PENTING: future dibuat di sini (lewat [_load]), BUKAN di dalam build(),
  /// supaya API tidak dipanggil ulang setiap kali widget di-rebuild.
  late Future<AirQuality> _future;

  /// Request terakhir disimpan agar tombol "Coba lagi" bisa mengulanginya.
  late Future<AirQuality> Function() _lastRequest;

  @override
  void initState() {
    super.initState();
    // Di initState tidak boleh memanggil setState, jadi isi langsung.
    _lastRequest = _loadInitial;
    _future = _lastRequest();
    _reloadHistory();
  }

  Future<void> _reloadHistory() async {
    final items = await _historyService.getAll();
    if (mounted) setState(() => _history = items);
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  /// Saat app dibuka: baca kota terakhir dari SharedPreferences,
  /// bila belum ada pakai kota default. Membaca storage & memanggil API
  /// ada dalam SATU future, jadi FutureBuilder tetap menampilkan loading.
  Future<AirQuality> _loadInitial() async {
    final saved = await _storage.loadLastCity();
    return _fetchAndSave(saved ?? AppConstants.defaultCity);
  }

  /// Ambil data AQI, lalu simpan kota HANYA jika berhasil
  /// (kota yang tidak ditemukan tidak ikut tersimpan).
  /// Jika [label] diisi (pencarian dari user), catat juga ke riwayat SQLite.
  Future<AirQuality> _fetchAndSave(String query, {String? label}) async {
    final data = await _service.fetchByCity(query);
    await _storage.saveLastCity(query);
    if (label != null) {
      await _historyService.add(query, label);
      _reloadHistory();
    }
    return data;
  }

  /// Satu-satunya tempat future diganti -> FutureBuilder otomatis
  /// kembali ke state loading lalu menampilkan hasil baru.
  void _load(Future<AirQuality> Function() request) {
    _lastRequest = request;
    // Pakai blok {} — arrow (=>) akan "mengembalikan" Future dari setState
    // dan Flutter menolaknya.
    setState(() {
      // .ignore() mencegah laporan "unhandled error" bila request gagal
      // SEBELUM FutureBuilder sempat mendengarkan (ia baru subscribe di
      // frame berikutnya). FutureBuilder tetap menerima error-nya.
      _future = request()..ignore();
    });
  }

  /// "jakarta" & "Jakarta " dianggap sama di riwayat (query di-lowercase),
  /// label chip dibuat rapi: "kota baru" -> "Kota Baru".
  void _searchCity(String city) {
    final query = city.trim().toLowerCase();
    final label = query
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
    _load(() => _fetchAndSave(query, label: label));
  }

  /// Saran kota dimuat lewat id stasiun ("@uid") agar tepat sasaran.
  /// Label chip = bagian pertama nama stasiun ("Maros, Indonesia" -> "Maros").
  void _selectStation(CitySuggestion s) => _load(
    () => _fetchAndSave(
      WaqiService.stationQuery(s.uid),
      label: s.name.split(',').first.trim(),
    ),
  );

  /// Tap chip riwayat -> muat ulang kota tersebut (dan naikkan ke atas).
  void _selectHistory(SearchHistory h) =>
      _load(() => _fetchAndSave(h.query, label: h.label));

  void _retry() => _load(_lastRequest);

  /// True selama pull-to-refresh berlangsung.
  bool _isRefreshing = false;

  /// Pull-to-refresh: ulangi request terakhir. RefreshIndicator menunggu
  /// Future ini selesai sebelum menyembunyikan spinner-nya.
  Future<void> _refresh() async {
    final future = _lastRequest()..ignore();
    setState(() {
      _isRefreshing = true;
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder, tidak perlu ditangani di sini.
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: GlassBackground(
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
                    Text('Kualitas Udara', style: AppTheme.title),
                    const SizedBox(height: 2),
                    Text('Data real-time dari WAQI', style: AppTheme.caption),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: GlassSearchBar(
                  onSubmitted: _searchCity,
                  onSuggestionSelected: _selectStation,
                  fetchSuggestions: _service.searchCities,
                ),
              ),
              // Chip riwayat hanya muncul bila sudah ada riwayat.
              if (_history.isNotEmpty) ...[
                HistoryChips(items: _history, onTap: _selectHistory),
                const SizedBox(height: 16),
              ],
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  color: AppTheme.accentCyan,
                  backgroundColor: AppTheme.navyLight,
                  child: FutureBuilder<AirQuality>(
                    future: _future,
                    builder: (context, snapshot) => AnimatedSwitcher(
                      // Transisi halus (fade + geser sedikit) antar state.
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0, 0.03),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: _buildState(snapshot),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Memilih tampilan sesuai state FutureBuilder.
  /// Key yang berbeda membuat AnimatedSwitcher tahu kapan harus animasi.
  Widget _buildState(AsyncSnapshot<AirQuality> snapshot) {
    final isWaiting = snapshot.connectionState != ConnectionState.done;

    // 1) LOADING — kecuali saat pull-to-refresh dan data lama masih ada:
    //    data lama tetap ditampilkan (FutureBuilder menyimpannya) supaya
    //    layar tidak "berkedip" ke skeleton.
    if (isWaiting && !(_isRefreshing && snapshot.hasData)) {
      return const LoadingView(key: ValueKey('loading'));
    }
    // 2) ERROR
    if (snapshot.hasError) {
      return ErrorView(
        key: ValueKey(snapshot.error),
        error: snapshot.error!,
        onRetry: _retry,
      );
    }
    // 3) SUKSES
    final data = snapshot.data!;
    return _AirQualityContent(
      key: ValueKey('${data.stationId}-${data.aqi}-${data.updatedAt}'),
      data: data,
    );
  }
}

/// Isi layar saat data berhasil dimuat: kartu AQI, tips, dan grid detail.
class _AirQualityContent extends StatelessWidget {
  const _AirQualityContent({super.key, required this.data});

  final AirQuality data;

  @override
  Widget build(BuildContext context) {
    final tiles = PollutantTile.listFor(data);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListView(
      // AlwaysScrollable agar pull-to-refresh tetap bisa walau konten pendek.
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 4, 20, 32 + bottomInset),
      children: [
        AqiCard(data: data),
        const SizedBox(height: 16),
        HealthTipCard(category: AqiCategory.fromAqi(data.aqi)),
        if (tiles.isNotEmpty) ...[
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text('Detail', style: AppTheme.subtitle),
          ),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.95,
            children: [
              for (var i = 0; i < tiles.length; i++)
                _StaggeredFadeIn(index: i, child: tiles[i]),
            ],
          ),
        ],
      ],
    );
  }
}

/// Tile muncul bergantian (fade + naik) — tile ke-i sedikit lebih lambat.
class _StaggeredFadeIn extends StatelessWidget {
  const _StaggeredFadeIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
