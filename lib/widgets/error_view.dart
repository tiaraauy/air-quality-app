import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/waqi_service.dart';
import 'blob_mascot.dart';
import 'soft_card.dart';

/// State ERROR: maskot bingung + judul + pesan ramah + tombol aksi.
/// Judul dipilih berdasarkan jenis error dari [WaqiException].
///
/// Jika [onBack] diisi (halaman kota), selalu ada jalan kembali ke Beranda.
/// Untuk "kota tidak ditemukan", "Coba lagi" tidak berguna sehingga
/// tombol utamanya langsung "Kembali ke Beranda".
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.onBack,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final title = _describe(error);
    final message = error is WaqiException
        ? (error as WaqiException).message
        : 'Terjadi kesalahan tak terduga. Silakan coba lagi.';

    return ListView(
      // AlwaysScrollable agar pull-to-refresh juga bisa dari layar error.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        SoftCard(
          borderRadius: AppTheme.radiusL,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            children: [
              const BlobMascot(
                color: AppTheme.sky,
                mood: BlobMood.confused,
                size: 110,
              ),
              const SizedBox(height: 16),
              Text(title, style: AppTheme.title, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(message, style: AppTheme.body, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ..._actions(),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _actions() {
    final notFound =
        error is WaqiException &&
        (error as WaqiException).type == WaqiErrorType.cityNotFound;
    final back = onBack;
    if (back != null && notFound) {
      return [
        _PrimaryButton(
          onPressed: back,
          icon: Icons.home_rounded,
          label: 'Kembali ke Beranda',
        ),
      ];
    }
    return [
      _PrimaryButton(
        onPressed: onRetry,
        icon: Icons.refresh_rounded,
        label: 'Coba lagi',
      ),
      if (back != null) ...[
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: back,
          style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
          icon: const Icon(Icons.home_rounded, size: 18),
          label: const Text('Kembali ke Beranda'),
        ),
      ],
    ];
  }

  static String _describe(Object error) {
    if (error is! WaqiException) return 'Ups, ada masalah';
    return switch (error.type) {
      WaqiErrorType.noInternet => 'Tidak ada koneksi',
      WaqiErrorType.timeout => 'Waktu habis',
      WaqiErrorType.cityNotFound => 'Kota tidak ditemukan',
      WaqiErrorType.invalidToken ||
      WaqiErrorType.missingToken => 'Masalah token API',
      WaqiErrorType.server => 'Server bermasalah',
    };
  }
}

/// Tombol pill gelap (gaya minimalis seperti referensi).
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.textPrimary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: const StadiumBorder(),
      ),
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: AppTheme.subtitle.copyWith(color: Colors.white, fontSize: 15),
      ),
    );
  }
}
