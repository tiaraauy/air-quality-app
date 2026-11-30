import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import 'soft_card.dart';

/// Satu kartu berisi daftar polutan, tiap baris punya bar berwarna
/// sesuai kategori AQI. Bentuk daftar (bukan grid) dipilih agar rapi
/// berapa pun jumlah polutan yang dikirim stasiun.
class PollutantCard extends StatelessWidget {
  const PollutantCard({super.key, required this.data});

  final AirQuality data;

  /// (label, keterangan, nilai) — hanya yang tersedia di respons API.
  static List<(String, String, double)> entriesFor(AirQuality d) => [
    if (d.pm25 != null) ('PM2.5', 'Partikel halus', d.pm25!),
    if (d.pm10 != null) ('PM10', 'Partikel kasar', d.pm10!),
    if (d.o3 != null) ('O₃', 'Ozon', d.o3!),
    if (d.no2 != null) ('NO₂', 'Nitrogen dioksida', d.no2!),
  ];

  @override
  Widget build(BuildContext context) {
    final entries = entriesFor(data);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.border),
            _PollutantRow(
              label: entries[i].$1,
              description: entries[i].$2,
              value: entries[i].$3,
            ),
          ],
        ],
      ),
    );
  }
}

class _PollutantRow extends StatelessWidget {
  const _PollutantRow({
    required this.label,
    required this.description,
    required this.value,
  });

  final String label;
  final String description;
  final double value;

  @override
  Widget build(BuildContext context) {
    final aqi = value.round();
    final color = AqiCategory.fromAqi(aqi).color;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTheme.subtitle.copyWith(fontSize: 15)),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(
                // Skala bar 0-300 (di atas 300 sudah "Berbahaya").
                value: (aqi / 300).clamp(0.03, 1.0),
                minHeight: 8,
                color: color,
                backgroundColor: AppTheme.tint(color, 0.18),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '$aqi',
              textAlign: TextAlign.right,
              style: AppTheme.subtitle,
            ),
          ),
        ],
      ),
    );
  }
}
