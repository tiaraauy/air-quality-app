import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';
import 'glass_card.dart';

/// Kartu kaca kecil untuk satu metrik (polutan atau cuaca).
class PollutantTile extends StatelessWidget {
  const PollutantTile({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  final String label;
  final double value;
  final String unit;
  final IconData icon;

  /// Membuat daftar tile HANYA untuk data yang tersedia di respons API
  /// (field yang null otomatis dilewati).
  static List<PollutantTile> listFor(AirQuality d) {
    // Catatan: nilai polutan dari WAQI berupa indeks AQI per polutan,
    // bukan konsentrasi µg/m³, sehingga satuannya "indeks".
    final entries = <(String, double?, String, IconData)>[
      ('PM2.5', d.pm25, 'indeks', Icons.grain_rounded),
      ('PM10', d.pm10, 'indeks', Icons.blur_on_rounded),
      ('O₃', d.o3, 'indeks', Icons.wb_sunny_outlined),
      ('NO₂', d.no2, 'indeks', Icons.factory_outlined),
      ('Suhu', d.temperature, '°C', Icons.thermostat_rounded),
      ('Kelembapan', d.humidity, '%', Icons.water_drop_outlined),
      ('Angin', d.wind, 'm/s', Icons.air_rounded),
    ];
    return [
      for (final (label, value, unit, icon) in entries)
        if (value != null)
          PollutantTile(label: label, value: value, unit: unit, icon: icon),
    ];
  }

  /// 28.0 -> "28", 28.45 -> "28.5"
  static String _format(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppTheme.radiusS,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: AppTheme.accentCyan),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _format(value),
                  style: AppTheme.title.copyWith(fontSize: 20, height: 1.1),
                ),
              ),
              Text(unit, style: AppTheme.caption.copyWith(fontSize: 10)),
            ],
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
