import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import 'glass_card.dart';

/// Kartu tips kesehatan singkat sesuai kategori AQI.
class HealthTipCard extends StatelessWidget {
  const HealthTipCard({super.key, required this.category});

  final AqiCategory category;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: category.color.withValues(alpha: 0.15),
              boxShadow: AppTheme.glow(category.color, strength: 0.8),
            ),
            child: Icon(
              Icons.health_and_safety_outlined,
              color: category.color,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tips Kesehatan',
                  style: AppTheme.subtitle.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(category.tip, style: AppTheme.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
