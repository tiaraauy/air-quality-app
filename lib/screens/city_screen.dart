import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';
import '../services/history_service.dart';
import '../services/storage_service.dart';
import '../services/waqi_service.dart';
import '../widgets/air_quality_view.dart';
import '../widgets/app_background.dart';

/// Halaman hasil pencarian satu kota.
///
/// Dibuka dari Beranda (search / saran / chip riwayat) dengan
/// Navigator.push, jadi selalu bisa kembali lewat tombol ← atau tombol
/// back HP — termasuk saat kota tidak ditemukan.
class CityScreen extends StatefulWidget {
  const CityScreen({
    super.key,
    required this.city,
    required this.service,
    required this.storage,
    required this.history,
    required this.isHomeCity,
  });

  final HomeCity city;
  final WaqiService service;
  final StorageService storage;
  final HistoryService history;

  /// True bila kota ini sudah jadi kota utama Beranda.
  final bool isHomeCity;

  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen> {
  late bool _isHome = widget.isHomeCity;

  /// Tombol "jadikan kota utama" baru muncul setelah data berhasil dimuat,
  /// supaya kota yang tidak ditemukan tidak bisa dijadikan kota utama.
  bool _loaded = false;

  /// Ambil data; HANYA pencarian yang berhasil dicatat ke riwayat SQLite.
  Future<AirQuality> _load() async {
    final data = await widget.service.fetchByCity(widget.city.query);
    await widget.history.add(widget.city.query, widget.city.label);
    return data;
  }

  Future<void> _setAsHome() async {
    await widget.storage.saveHomeCity(widget.city);
    if (!mounted) return;
    setState(() => _isHome = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${widget.city.label} jadi kota utama di Beranda'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _backToHome() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(
                  children: [
                    _RoundButton(
                      tooltip: 'Kembali ke Beranda',
                      onPressed: _backToHome,
                      icon: Icons.arrow_back_rounded,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.city.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.title,
                      ),
                    ),
                    if (_loaded)
                      _RoundButton(
                        tooltip: _isHome
                            ? 'Sudah jadi kota utama'
                            : 'Jadikan kota utama',
                        onPressed: _isHome ? null : _setAsHome,
                        icon: _isHome
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: _isHome
                            ? AppTheme.aqiModerate
                            : AppTheme.textPrimary,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: AirQualityLoader(
                  load: _load,
                  onLoaded: (_) {
                    if (!_loaded) setState(() => _loaded = true);
                  },
                  onBack: _backToHome,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol bulat putih dengan bayangan halus (gaya referensi).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.color = AppTheme.textPrimary,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: AppTheme.softShadow,
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.surface,
          disabledBackgroundColor: AppTheme.surface,
          fixedSize: const Size.square(46),
        ),
        icon: Icon(icon, color: color),
      ),
    );
  }
}
