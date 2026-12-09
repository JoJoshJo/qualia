import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'rope_physics.dart';

/// Draws the cord and bulb exactly like design/mockups/qualia-pull-cord.html.
class PullCordPainter extends CustomPainter {
  PullCordPainter({required this.rope, required this.lit, required this.cordColor, super.repaint});

  final RopePhysics rope;

  /// Light mode: the bulb is on.
  final bool lit;
  final Color cordColor;

  static const _capDark = Color(0xFF8A97A8);
  static const _capLight = AppColors.slate;
  static const _ridgeDark = Color(0xFF6F7D8F);
  static const _ridgeLight = AppColors.navy;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = rope.points;
    final n = pts.length;

    // Cord: quadratic smoothing through midpoints, then straight to the bulb.
    final cord = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 1; i < n - 2; i++) {
      final mid = Offset.lerp(pts[i], pts[i + 1], 0.5)!;
      cord.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    cord.lineTo(pts[n - 1].dx, pts[n - 1].dy);
    canvas.drawPath(
      cord,
      Paint()
        ..color = cordColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final b = pts[n - 1];
    canvas
      ..save()
      ..translate(b.dx, b.dy)
      ..rotate(-rope.angle);

    final g = lit ? 1.0 : rope.glow;
    if (g > 0.02) {
      const c = Offset(0, 22);
      canvas.drawCircle(
        c,
        70,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.fromRGBO(255, 214, 140, 0.55 * g), const Color.fromRGBO(255, 214, 140, 0)],
            stops: const [2 / 70, 1],
          ).createShader(Rect.fromCircle(center: c, radius: 70)),
      );
    }

    // Cap with two ridges.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-5, 0, 10, 9), const Radius.circular(2)),
      Paint()..color = lit ? _capLight : _capDark,
    );
    final ridge = Paint()..color = lit ? _ridgeLight : _ridgeDark;
    canvas
      ..drawRect(const Rect.fromLTWH(-5, 3, 10, 1.2), ridge)
      ..drawRect(const Rect.fromLTWH(-5, 6, 10, 1.2), ridge);

    // Glass.
    final bulb = Path()
      ..moveTo(-5, 9)
      ..cubicTo(-5, 13, -12, 15, -12, 23)
      ..arcTo(Rect.fromCircle(center: const Offset(0, 23), radius: 12), math.pi, -math.pi, false)
      ..cubicTo(12, 15, 5, 13, 5, 9)
      ..close();
    final on = lit || g > 0.3;
    canvas.drawPath(
      bulb,
      Paint()
        ..shader = (on
                ? const RadialGradient(
                    radius: 0.5,
                    focal: Alignment(-3 / 14, -4 / 14),
                    focalRadius: 1 / 28,
                    colors: [Color(0xFFFFFAF0), Color(0xFFFFE2A3), AppColors.gold],
                    stops: [0, 0.5, 1],
                  )
                : const RadialGradient(
                    radius: 0.5,
                    focal: Alignment(-3 / 14, -4 / 14),
                    focalRadius: 1 / 28,
                    colors: [Color.fromRGBO(255, 255, 255, 0.55), Color.fromRGBO(204, 214, 224, 0.18)],
                  ))
            .createShader(Rect.fromCircle(center: const Offset(0, 22), radius: 14)),
    );
    canvas.drawPath(
      bulb,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = on ? const Color.fromRGBO(217, 178, 111, 0.9) : const Color.fromRGBO(204, 214, 224, 0.6),
    );

    // Filament.
    canvas.drawPath(
      Path()
        ..moveTo(-3, 10)
        ..lineTo(-2, 20)
        ..quadraticBezierTo(0, 23, 2, 20)
        ..lineTo(3, 10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = on ? const Color(0xFFC9852F) : const Color.fromRGBO(204, 214, 224, 0.7),
    );
    canvas.restore();
  }

  /// Only the bulb takes touches; everything else passes through.
  @override
  bool? hitTest(Offset position) => rope.hits(position);

  @override
  bool shouldRepaint(PullCordPainter old) =>
      old.lit != lit || old.cordColor != cordColor || old.rope != rope;
}
