import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import 'soft_card.dart';

/// Kartu tips kesehatan singkat sesuai kategori AQI.
class HealthTipCard extends StatelessWidget {
  const HealthTipCard({super.key, required this.category});

  final AqiCategory category;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.tint(category.color, 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.favorite_rounded,
              color: category.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tips Kesehatan', style: AppTheme.subtitle),
                const SizedBox(height: 2),
                Text(category.tip, style: AppTheme.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
