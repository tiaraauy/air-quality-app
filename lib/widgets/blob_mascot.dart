import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/aqi_utils.dart';
import '../core/theme.dart';

/// Ekspresi maskot.
enum BlobMood {
  happy, // senyum lebar + pipi merona
  calm, // senyum kecil
  meh, // mulut datar
  sad, // cemberut
  masked, // pakai masker (udara tidak sehat)
  confused, // untuk layar error
}

/// Maskot "blob" imut yang digambar dengan CustomPainter (tanpa aset gambar).
/// Warna & ekspresinya mengikuti kategori AQI, dan ia "bernapas" pelan.
class BlobMascot extends StatefulWidget {
  const BlobMascot({
    super.key,
    required this.color,
    required this.mood,
    this.size = 120,
  });

  /// Maskot sesuai kategori AQI.
  factory BlobMascot.forCategory(AqiCategory category, {double size = 120}) {
    final mood = switch (category) {
      AqiCategory.good => BlobMood.happy,
      AqiCategory.moderate => BlobMood.calm,
      AqiCategory.sensitive => BlobMood.meh,
      AqiCategory.unhealthy => BlobMood.sad,
      AqiCategory.veryUnhealthy || AqiCategory.hazardous => BlobMood.masked,
    };
    return BlobMascot(color: category.color, mood: mood, size: size);
  }

  final Color color;
  final BlobMood mood;
  final double size;

  @override
  State<BlobMascot> createState() => _BlobMascotState();
}

class _BlobMascotState extends State<BlobMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  /// Animasi napas dimatikan bila user memilih "kurangi gerakan"
  /// (juga dipakai di widget test agar pumpAndSettle bisa selesai).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Maskot',
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _breath,
          builder: (context, _) => CustomPaint(
            painter: _BlobPainter(
              color: widget.color,
              mood: widget.mood,
              t: Curves.easeInOut.transform(_breath.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter({required this.color, required this.mood, required this.t});

  final Color color;
  final BlobMood mood;

  /// 0..1 — fase napas (badan sedikit melebar & meninggi bergantian).
  final double t;

  static const _ink = Color(0xFF1E2A35);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w / 2, w / 2 + w * 0.03);
    final r = w * 0.40;

    // ---- Badan: lingkaran bergelombang lembut (5 "tonjolan") ----
    final body = Path();
    const steps = 90;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * 2 * math.pi;
      final wobble = 1 + 0.045 * math.sin(3 * a + 0.6 + t * 0.6);
      final sx = 1 + 0.025 * t; // napas: sedikit melebar
      final sy = 1 - 0.025 * t;
      final p = Offset(
        c.dx + r * wobble * sx * math.cos(a),
        c.dy + r * wobble * sy * math.sin(a),
      );
      i == 0 ? body.moveTo(p.dx, p.dy) : body.lineTo(p.dx, p.dy);
    }
    body.close();

    // Bayangan lembut di bawah badan.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + r * 1.12),
        width: r * 1.3,
        height: r * 0.16,
      ),
      Paint()..color = color.withValues(alpha: 0.18),
    );

    // Gradasi: lebih terang di kiri-atas, seperti referensi.
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.0,
          colors: [Color.lerp(color, Colors.white, 0.45)!, color],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.1)),
    );

    // Kilau kecil di kiri atas.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx - r * 0.45, c.dy - r * 0.55),
        width: r * 0.28,
        height: r * 0.16,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // ---- Wajah ----
    final ink = Paint()..color = _ink;
    final stroke = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round;

    final eyeY = c.dy - r * 0.05;
    final eyeDx = r * 0.42;
    final eyeR = r * 0.14;

    if (mood == BlobMood.confused) {
      // Mata spiral sederhana: satu titik, satu "x" kecil.
      canvas.drawCircle(Offset(c.dx - eyeDx, eyeY), eyeR, ink);
      final e = Offset(c.dx + eyeDx, eyeY);
      final d = eyeR * 0.9;
      canvas.drawLine(e + Offset(-d, -d), e + Offset(d, d), stroke);
      canvas.drawLine(e + Offset(-d, d), e + Offset(d, -d), stroke);
    } else {
      for (final dx in [-eyeDx, eyeDx]) {
        canvas.drawCircle(Offset(c.dx + dx, eyeY), eyeR, ink);
        // Titik putih di mata -> terlihat lebih hidup.
        canvas.drawCircle(
          Offset(c.dx + dx + eyeR * 0.35, eyeY - eyeR * 0.35),
          eyeR * 0.32,
          Paint()..color = Colors.white,
        );
      }
    }

    // Pipi merona untuk mood senang.
    if (mood == BlobMood.happy || mood == BlobMood.calm) {
      final blush = Paint()
        ..color = const Color(0xFFFF8FA3).withValues(alpha: 0.45);
      for (final dx in [-r * 0.6, r * 0.6]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx + dx * 1.08, eyeY + r * 0.28),
            width: r * 0.24,
            height: r * 0.13,
          ),
          blush,
        );
      }
    }

    final mouthY = c.dy + r * 0.3;
    final mw = r * 0.26;
    switch (mood) {
      case BlobMood.happy:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, mouthY - mw * 0.35),
            width: mw * 2,
            height: mw * 1.5,
          ),
          0.15 * math.pi,
          0.7 * math.pi,
          false,
          stroke,
        );
      case BlobMood.calm:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, mouthY - mw * 0.4),
            width: mw * 1.4,
            height: mw * 0.9,
          ),
          0.2 * math.pi,
          0.6 * math.pi,
          false,
          stroke,
        );
      case BlobMood.meh:
        canvas.drawLine(
          Offset(c.dx - mw * 0.6, mouthY),
          Offset(c.dx + mw * 0.6, mouthY),
          stroke,
        );
      case BlobMood.sad || BlobMood.confused:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(c.dx, mouthY + mw * 0.45),
            width: mw * 1.4,
            height: mw * 0.9,
          ),
          1.2 * math.pi,
          0.6 * math.pi,
          false,
          stroke,
        );
      case BlobMood.masked:
        // Masker putih membulat dengan tali tipis.
        final mask = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, mouthY + r * 0.02),
            width: r * 0.95,
            height: r * 0.48,
          ),
          Radius.circular(r * 0.16),
        );
        final strap = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.02;
        canvas.drawLine(
          mask.outerRect.topLeft + Offset(0, r * 0.08),
          Offset(c.dx - r * 0.85, eyeY + r * 0.05),
          strap,
        );
        canvas.drawLine(
          mask.outerRect.topRight + Offset(0, r * 0.08),
          Offset(c.dx + r * 0.85, eyeY + r * 0.05),
          strap,
        );
        canvas.drawRRect(mask, Paint()..color = Colors.white);
        final fold = Paint()
          ..color = AppTheme.border
          ..strokeWidth = w * 0.012;
        for (final dy in [-0.08, 0.08]) {
          canvas.drawLine(
            Offset(mask.left + r * 0.15, mask.center.dy + r * dy),
            Offset(mask.right - r * 0.15, mask.center.dy + r * dy),
            fold,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.t != t || old.color != color || old.mood != mood;
}
