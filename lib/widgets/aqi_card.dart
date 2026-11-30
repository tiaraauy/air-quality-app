import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import 'blob_mascot.dart';
import 'soft_card.dart';

/// Kartu utama: nama stasiun, angka AQI besar, kategori, maskot, dan
/// waktu update. Latar kartu diberi semburat warna kategori AQI.
class AqiCard extends StatelessWidget {
  const AqiCard({super.key, required this.data});

  final AirQuality data;

  @override
  Widget build(BuildContext context) {
    final category = AqiCategory.fromAqi(data.aqi);

    return SoftCard(
      borderRadius: AppTheme.radiusL,
      padding: const EdgeInsets.fromLTRB(22, 20, 16, 20),
      color: AppTheme.tint(category.color, 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_rounded, size: 16, color: category.color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  data.cityName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Indeks Kualitas Udara', style: AppTheme.caption),
                    const SizedBox(height: 4),
                    // Animasi angka "menghitung naik" dari 0 ke nilai AQI.
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: data.aqi.toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Text(
                        '${value.round()}',
                        semanticsLabel: 'AQI ${data.aqi}',
                        style: AppTheme.aqiNumber,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _CategoryPill(category: category),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BlobMascot.forCategory(category, size: 116),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppTheme.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.updatedAt == null
                      ? 'Waktu update tidak tersedia'
                      : 'Diperbarui ${_formatTime(data.updatedAt!)}',
                  style: AppTheme.caption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Contoh hasil: "28 Nov 2026, 19.00" (format Indonesia, tanpa paket intl).
  static String _formatTime(DateTime t) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.day} ${months[t.month - 1]} ${t.year}, '
        '${two(t.hour)}.${two(t.minute)}';
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.category});

  final AqiCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: category.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              category.label,
              style: AppTheme.caption.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
