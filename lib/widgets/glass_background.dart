import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Latar belakang gradient navy + beberapa orb biru yang di-blur.
/// Orb inilah yang membuat efek kaca terlihat: GlassCard mem-blur orb
/// yang berada di belakangnya.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
      child: Stack(
        children: [
          const _Orb(
            alignment: Alignment(-1.3, -0.85),
            size: 280,
            color: AppTheme.accentBlue,
          ),
          const _Orb(
            alignment: Alignment(1.4, -0.1),
            size: 240,
            color: AppTheme.accentCyan,
            opacity: 0.35,
          ),
          const _Orb(
            alignment: Alignment(-0.6, 1.2),
            size: 300,
            color: Color(0xFF6366F1), // indigo agar transisi lebih kaya
            opacity: 0.4,
          ),
          // Blur besar di atas orb supaya tepinya lembut seperti cahaya.
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: const SizedBox.expand(),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({
    required this.alignment,
    required this.size,
    required this.color,
    this.opacity = 0.5,
  });

  final Alignment alignment;
  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
