import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/waqi_service.dart';
import 'glass_card.dart';

/// State ERROR: ikon + judul + pesan ramah + tombol "Coba lagi".
/// Ikon & judul dipilih berdasarkan jenis error dari [WaqiException].
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = _describe(error);
    final message = error is WaqiException
        ? (error as WaqiException).message
        : 'Terjadi kesalahan tak terduga. Silakan coba lagi.';

    return ListView(
      // AlwaysScrollable agar pull-to-refresh juga bisa dari layar error.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        GlassCard(
          borderRadius: AppTheme.radiusL,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentBlue.withValues(alpha: 0.15),
                  boxShadow: AppTheme.glow(AppTheme.accentBlue),
                ),
                child: Icon(icon, size: 36, color: AppTheme.accentCyan),
              ),
              const SizedBox(height: 20),
              Text(title, style: AppTheme.title, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(message, style: AppTheme.body, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              _RetryButton(onPressed: onRetry),
            ],
          ),
        ),
      ],
    );
  }

  static (IconData, String) _describe(Object error) {
    if (error is! WaqiException) {
      return (Icons.error_outline_rounded, 'Ups, ada masalah');
    }
    return switch (error.type) {
      WaqiErrorType.noInternet => (Icons.wifi_off_rounded, 'Tidak ada koneksi'),
      WaqiErrorType.timeout => (Icons.hourglass_empty_rounded, 'Waktu habis'),
      WaqiErrorType.cityNotFound => (
        Icons.location_off_outlined,
        'Kota tidak ditemukan',
      ),
      WaqiErrorType.invalidToken || WaqiErrorType.missingToken => (
        Icons.key_off_rounded,
        'Masalah token API',
      ),
      WaqiErrorType.server => (Icons.cloud_off_rounded, 'Server bermasalah'),
    };
  }
}

/// Tombol pill dengan gradient biru -> cyan dan glow.
class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        gradient: const LinearGradient(
          colors: [AppTheme.accentBlue, AppTheme.accentCyan],
        ),
        boxShadow: AppTheme.glow(AppTheme.accentCyan),
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          shape: const StadiumBorder(),
        ),
        icon: const Icon(Icons.refresh_rounded),
        label: Text(
          'Coba lagi',
          style: AppTheme.subtitle.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
