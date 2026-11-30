import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Kartu kaca reusable (glassmorphism).
///
/// Cara kerja efek kaca:
/// 1. [ClipRRect] memotong area sesuai radius supaya blur tidak "bocor".
/// 2. [BackdropFilter] mem-blur apa pun yang ada DI BELAKANG kartu (orb biru).
/// 3. Container di atasnya memberi isi putih transparan + border tipis.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.spacing),
    this.borderRadius = AppTheme.radiusM,
    this.fillOpacity = AppTheme.glassFillOpacity,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double fillOpacity;

  /// Jika diisi, kartu diberi glow berwarna di sekelilingnya.
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return DecoratedBox(
      // Glow diletakkan di luar ClipRRect agar tidak ikut terpotong.
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: glowColor == null ? null : AppTheme.glow(glowColor!),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTheme.glassBlur,
            sigmaY: AppTheme.glassBlur,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              // Gradient tipis putih -> lebih transparan, kesan kaca berkilau.
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: fillOpacity + 0.04),
                  Colors.white.withValues(alpha: fillOpacity - 0.04),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: AppTheme.glassBorderOpacity,
                ),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
