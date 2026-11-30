import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import 'glass_card.dart';

/// Kartu utama: nama kota, angka AQI besar, kategori, dan waktu update.
/// Warna glow & label mengikuti kategori AQI.
class AqiCard extends StatelessWidget {
  const AqiCard({super.key, required this.data});

  final AirQuality data;

  @override
  Widget build(BuildContext context) {
    final category = AqiCategory.fromAqi(data.aqi);

    return GlassCard(
      borderRadius: AppTheme.radiusL,
      glowColor: category.color,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          // Orb dekoratif berwarna kategori di pojok kanan atas kartu,
          // memberi kesan "cahaya" di balik kaca seperti referensi.
          Positioned(
            top: -70,
            right: -50,
            child: IgnorePointer(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      category.color.withValues(alpha: 0.35),
                      category.color.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 18,
                      color: AppTheme.accentCyan,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        data.cityName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subtitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Indeks Kualitas Udara', style: AppTheme.caption),
                const SizedBox(height: 6),
                // Animasi angka "menghitung naik" dari 0 ke nilai AQI.
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: data.aqi.toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Text(
                    '${value.round()}',
                    semanticsLabel: 'AQI ${data.aqi}',
                    style: AppTheme.aqiNumber.copyWith(
                      // Bayangan berwarna kategori agar angka terlihat menyala.
                      shadows: [
                        Shadow(
                          color: category.color.withValues(alpha: 0.6),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _CategoryPill(category: category),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 16,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: category.color.withValues(alpha: 0.5)),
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
              boxShadow: AppTheme.glow(category.color, strength: 2),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              category.label,
              style: AppTheme.body.copyWith(
                color: category.color,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
