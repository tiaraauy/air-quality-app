import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';
import 'soft_card.dart';

/// Satu metrik cuaca yang siap ditampilkan.
class _Metric {
  const _Metric({
    required this.title,
    required this.value,
    required this.unit,
    required this.note,
    required this.color,
    required this.gauge,
  });

  final String title;
  final String value;
  final String unit;
  final String note;
  final Color color;
  final Widget gauge;
}

/// Kartu-kartu cuaca bergaya referensi: judul, gauge imut, angka besar,
/// dan keterangan singkat. Disusun 2 kolom; bila jumlahnya ganjil, kartu
/// terakhir dibuat selebar penuh supaya tidak ada kartu yang "sendirian".
class WeatherCards extends StatelessWidget {
  const WeatherCards({super.key, required this.data});

  final AirQuality data;

  static bool hasData(AirQuality d) =>
      d.temperature != null || d.humidity != null || d.wind != null;

  /// 28.0 -> "28", 28.45 -> "28.5"
  static String _format(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  List<_Metric> _metrics() {
    final d = data;
    return [
      if (d.temperature != null)
        _Metric(
          title: 'Suhu',
          value: _format(d.temperature!),
          unit: '°C',
          note: switch (d.temperature!) {
            < 20 => 'Sejuk',
            < 28 => 'Nyaman',
            < 33 => 'Hangat',
            _ => 'Panas',
          },
          color: const Color(0xFFF7A26B),
          gauge: _CapsuleGauge(
            fraction: (d.temperature! / 45).clamp(0.0, 1.0),
            color: const Color(0xFFF7A26B),
          ),
        ),
      if (d.humidity != null)
        _Metric(
          title: 'Kelembapan',
          value: _format(d.humidity!),
          unit: '%',
          note: switch (d.humidity!) {
            < 30 => 'Kering',
            <= 60 => 'Nyaman',
            _ => 'Lembap',
          },
          color: const Color(0xFFF4BE2C),
          gauge: _CapsuleGauge(
            fraction: (d.humidity! / 100).clamp(0.0, 1.0),
            color: const Color(0xFFF4BE2C),
          ),
        ),
      if (d.wind != null)
        _Metric(
          title: 'Angin',
          value: _format(d.wind!),
          unit: 'm/s',
          note: switch (d.wind!) {
            < 0.5 => 'Tenang',
            < 3.4 => 'Sepoi-sepoi',
            < 8 => 'Sedang',
            _ => 'Kencang',
          },
          color: AppTheme.sky,
          gauge: const _IconBadge(icon: Icons.air_rounded, color: AppTheme.sky),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _metrics();
    final rows = <Widget>[];
    for (var i = 0; i < metrics.length; i += 2) {
      final hasPair = i + 1 < metrics.length;
      rows.add(
        hasPair
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _TallTile(metric: metrics[i])),
                    const SizedBox(width: 14),
                    Expanded(child: _TallTile(metric: metrics[i + 1])),
                  ],
                ),
              )
            : _WideTile(metric: metrics[i]),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          rows[i],
        ],
      ],
    );
  }
}

class _TallTile extends StatelessWidget {
  const _TallTile({required this.metric});

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(metric.title, style: AppTheme.subtitle),
          const SizedBox(height: 14),
          Center(child: SizedBox(height: 76, child: metric.gauge)),
          const SizedBox(height: 14),
          _Value(metric: metric),
          Text(metric.note, style: AppTheme.body.copyWith(height: 1.3)),
        ],
      ),
    );
  }
}

class _WideTile extends StatelessWidget {
  const _WideTile({required this.metric});

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(metric.title, style: AppTheme.subtitle),
                const SizedBox(height: 10),
                _Value(metric: metric),
                Text(metric.note, style: AppTheme.body.copyWith(height: 1.3)),
              ],
            ),
          ),
          SizedBox(height: 76, child: metric.gauge),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// Angka besar + satuan kecil, mis. "68 %".
class _Value extends StatelessWidget {
  const _Value({required this.metric});

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: metric.value,
              style: AppTheme.title.copyWith(fontSize: 32, height: 1.1),
            ),
            TextSpan(
              text: ' ${metric.unit}',
              style: AppTheme.body.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kapsul vertikal yang terisi dari bawah (seperti referensi kelembapan).
class _CapsuleGauge extends StatelessWidget {
  const _CapsuleGauge({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraction),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, f, _) => Container(
        width: 38,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppTheme.tint(color, 0.28),
          borderRadius: BorderRadius.circular(100),
        ),
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: f.clamp(0.08, 1.0),
          widthFactor: 1,
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}

/// Ikon di dalam lingkaran pastel.
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.tint(color, 0.22),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 36),
      ),
    );
  }
}
