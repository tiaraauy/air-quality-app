import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import 'aqi_card.dart';
import 'error_view.dart';
import 'forecast_card.dart';
import 'health_tip_card.dart';
import 'loading_view.dart';
import 'pollutant_card.dart';
import 'weather_cards.dart';

/// Memuat lalu menampilkan data kualitas udara, dipakai oleh Beranda
/// maupun halaman kota. Menangani 3 state FutureBuilder (loading, error,
/// sukses) + pull-to-refresh.
class AirQualityLoader extends StatefulWidget {
  const AirQualityLoader({
    super.key,
    required this.load,
    this.onLoaded,
    this.onBack,
  });

  /// Dipanggil setiap kali perlu memuat (awal, "Coba lagi", refresh).
  final Future<AirQuality> Function() load;

  /// Dipanggil saat data berhasil dimuat.
  final ValueChanged<AirQuality>? onLoaded;

  /// Jika diisi, layar error menampilkan tombol "Kembali ke Beranda".
  final VoidCallback? onBack;

  @override
  State<AirQualityLoader> createState() => _AirQualityLoaderState();
}

class _AirQualityLoaderState extends State<AirQualityLoader> {
  /// PENTING: future dibuat di initState / aksi user, BUKAN di build(),
  /// supaya API tidak dipanggil ulang setiap kali widget di-rebuild.
  late Future<AirQuality> _future = _start();

  /// True selama pull-to-refresh berlangsung.
  bool _isRefreshing = false;

  Future<AirQuality> _start() {
    final future = widget.load();
    future.then((d) {
      if (mounted) widget.onLoaded?.call(d);
    }, onError: (_) {});
    // .ignore() mencegah laporan "unhandled error" bila request gagal
    // SEBELUM FutureBuilder sempat mendengarkan. FutureBuilder tetap
    // menerima error-nya.
    return future..ignore();
  }

  // Pakai blok {} — arrow (=>) akan "mengembalikan" Future dari setState
  // dan Flutter menolaknya.
  void _retry() {
    setState(() {
      _future = _start();
    });
  }

  /// RefreshIndicator menunggu Future ini selesai sebelum spinner hilang.
  Future<void> _refresh() async {
    final future = _start();
    setState(() {
      _isRefreshing = true;
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppTheme.primary,
      backgroundColor: AppTheme.surface,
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
    );
  }

  Widget _buildState(AsyncSnapshot<AirQuality> snapshot) {
    final isWaiting = snapshot.connectionState != ConnectionState.done;

    // 1) LOADING — saat pull-to-refresh, data lama tetap tampil.
    if (isWaiting && !(_isRefreshing && snapshot.hasData)) {
      return const LoadingView(key: ValueKey('loading'));
    }
    // 2) ERROR
    if (snapshot.hasError) {
      return ErrorView(
        key: ValueKey(snapshot.error),
        error: snapshot.error!,
        onRetry: _retry,
        onBack: widget.onBack,
      );
    }
    // 3) SUKSES
    final data = snapshot.data!;
    return AirQualityContent(
      key: ValueKey('${data.stationId}-${data.aqi}-${data.updatedAt}'),
      data: data,
    );
  }
}

/// Isi layar saat data berhasil dimuat. Setiap bagian hanya muncul bila
/// datanya tersedia dari API.
class AirQualityContent extends StatelessWidget {
  const AirQualityContent({super.key, required this.data});

  final AirQuality data;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final sections = <Widget>[
      AqiCard(data: data),
      HealthTipCard(category: AqiCategory.fromAqi(data.aqi)),
      if (data.forecast.isNotEmpty)
        _Section(
          title: 'Perkiraan Harian',
          subtitle: 'Rata-rata PM2.5 per hari',
          child: ForecastCard(days: data.forecast),
        ),
      if (PollutantCard.entriesFor(data).isNotEmpty)
        _Section(
          title: 'Polutan',
          child: PollutantCard(data: data),
        ),
      if (WeatherCards.hasData(data))
        _Section(
          title: 'Cuaca',
          child: WeatherCards(data: data),
        ),
    ];

    return ListView(
      // AlwaysScrollable agar pull-to-refresh tetap bisa walau konten pendek.
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 4, 20, 32 + bottomInset),
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _StaggeredFadeIn(index: i, child: sections[i]),
        ],
      ],
    );
  }
}

/// Judul bagian + isinya.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(title, style: AppTheme.title.copyWith(fontSize: 19)),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption,
                  ),
                ),
              ],
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// Bagian muncul bergantian (fade + naik).
class _StaggeredFadeIn extends StatelessWidget {
  const _StaggeredFadeIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + index * 80),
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
