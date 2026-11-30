import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'glass_card.dart';

/// State LOADING: kerangka (skeleton) bergaya kaca yang "berkilau"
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
                Colors.white.withValues(alpha: 0.12),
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
            GlassCard(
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
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: List.generate(
                6,
                (_) => const GlassCard(
                  borderRadius: AppTheme.radiusS,
                  child: SizedBox.expand(),
                ),
              ),
            ),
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
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
