import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Kartu putih membulat dengan bayangan halus — blok dasar semua tampilan.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = AppTheme.radiusM,
    this.color = AppTheme.surface,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  /// Warna isi; pakai [AppTheme.tint] untuk kartu pastel.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: AppTheme.softShadow,
      ),
      child: child,
    );
  }
}
