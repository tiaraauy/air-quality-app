import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';
import '../models/air_quality.dart';
import 'soft_card.dart';

/// Prakiraan PM2.5 harian (maks. 7 hari).
///
/// Hari-hari dibagi rata memenuhi lebar kartu (tanpa ruang kosong di
/// kanan). Hanya bila layar terlalu sempit, daftar bisa digeser horizontal.
///
/// Catatan: API WAQI hanya menyediakan prakiraan HARIAN, bukan per jam,
/// jadi tampilan ini sengaja per hari.
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key, required this.days});

  final List<DailyForecast> days;

  /// Lebar minimum satu hari agar label & lingkaran angka tetap lega.
  static const double _minItemWidth = 56;
  static const double _gap = 4;
  static const double _sidePadding = 12;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: SizedBox(
        height: 118,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final available = constraints.maxWidth - 2 * _sidePadding;
            final needed =
                days.length * _minItemWidth + (days.length - 1) * _gap;

            // Muat semua -> bagi rata selebar kartu.
            if (needed <= available) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
                child: Row(
                  children: [
                    for (var i = 0; i < days.length; i++) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      Expanded(child: _DayItem(day: days[i])),
                    ],
                  ],
                ),
              );
            }

            // Layar sempit -> geser horizontal.
            return ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: _gap),
              itemBuilder: (context, i) =>
                  SizedBox(width: 64, child: _DayItem(day: days[i])),
            );
          },
        ),
      ),
    );
  }
}

class _DayItem extends StatelessWidget {
  const _DayItem({required this.day});

  final DailyForecast day;

  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  String _dayLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = DateTime(
      day.day.year,
      day.day.month,
      day.day.day,
    ).difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    return _days[day.day.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final color = AqiCategory.fromAqi(day.avg).color;
    final isToday = _dayLabel() == 'Hari ini';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusS),
        color: isToday ? AppTheme.primarySoft : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _dayLabel(),
            style: AppTheme.caption.copyWith(
              fontSize: 12,
              color: isToday ? AppTheme.textPrimary : AppTheme.textSecondary,
              fontWeight: isToday ? FontWeight.w800 : null,
            ),
          ),
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.tint(color, 0.30),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Text(
              '${day.avg}',
              style: AppTheme.body.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
          Text(
            '${day.min}–${day.max}',
            style: AppTheme.caption.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
