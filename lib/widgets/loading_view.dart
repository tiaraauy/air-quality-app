import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'soft_card.dart';

/// State LOADING: kerangka (skeleton) kartu putih yang "berkilau"
/// (shimmer) dengan bentuk yang sama seperti konten aslinya.
class LoadingView extends StatefulWidget {
  const LoadingView({super.key});

  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView>
    with SingleTickerProviderStateMixin {
  // Controller menggerakkan kilau dari kiri ke kanan berulang-ulang.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat data kualitas udara',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) {
            final dx = rect.width * (2 * _controller.value - 1);
            return LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: 0.7),
                Colors.white.withValues(alpha: 0),
              ],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(rect.shift(Offset(dx, 0)));
          },
          child: child,
        ),
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            SoftCard(
              borderRadius: AppTheme.radiusL,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _Bone(width: 180, height: 16),
                  SizedBox(height: 28),
                  _Bone(width: 130, height: 88),
                  SizedBox(height: 18),
                  _Bone(width: 110, height: 32, radius: 100),
                  SizedBox(height: 22),
                  _Bone(width: 160, height: 12),
                ],
              ),
            ),
            for (final height in const [88.0, 140.0, 200.0]) ...[
              const SizedBox(height: 16),
              SoftCard(child: SizedBox(height: height - 32)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Satu "tulang" skeleton: kotak putih transparan membulat.
class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, this.radius = 10});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
