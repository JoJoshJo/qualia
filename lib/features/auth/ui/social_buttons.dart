import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// 52-high rounded button used on the welcome screen.
class AuthButton extends StatelessWidget {
  const AuthButton._({
    required this.label,
    required this.leading,
    required this.onPressed,
    required this.loading,
    required this.cream,
  });

  /// Continue with Apple: cream fill, navy text.
  factory AuthButton.apple({VoidCallback? onPressed, bool loading = false}) => AuthButton._(
        label: 'Continue with Apple',
        leading: const Icon(Icons.apple, size: 22, color: AppColors.navy),
        onPressed: onPressed,
        loading: loading,
        cream: true,
      );

  /// Continue with Google: frosted glass.
  factory AuthButton.google({VoidCallback? onPressed, bool loading = false}) => AuthButton._(
        label: 'Continue with Google',
        leading: const SizedBox.square(dimension: 18, child: CustomPaint(painter: _GoogleG())),
        onPressed: onPressed,
        loading: loading,
        cream: false,
      );

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;
  final bool loading;
  final bool cream;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    final fg = cream ? AppColors.navy : AppColors.cream;
    final button = Material(
      color: cream ? AppColors.cream : const Color(0x1AFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: cream ? BorderSide.none : const BorderSide(color: Color(0x2EFFFFFF)),
      ),
      child: InkWell(
        onTap: loading ? null : onPressed,
        borderRadius: radius,
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: Center(
            child: loading
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      leading,
                      const SizedBox(width: 10),
                      Text(label, style: AppText.body(size: 15, weight: FontWeight.w500, color: fg)),
                    ],
                  ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null && !loading ? 0.5 : 1,
        child: cream
            ? button
            : ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: button,
                ),
              ),
      ),
    );
  }
}

/// Four-colour Google "G", drawn so we don't need an SVG package.
class _GoogleG extends CustomPainter {
  const _GoogleG();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s - stroke, s - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    double rad(double deg) => deg * math.pi / 180;

    // Angles are clockwise from 3 o'clock; the gap is top-right (315°–360°).
    canvas.drawArc(rect, rad(0), rad(45), false, paint..color = _blue);
    canvas.drawArc(rect, rad(45), rad(110), false, paint..color = _green);
    canvas.drawArc(rect, rad(155), rad(55), false, paint..color = _yellow);
    canvas.drawArc(rect, rad(210), rad(105), false, paint..color = _red);

    // Crossbar.
    final bar = Paint()..color = _blue;
    canvas.drawRect(Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2, stroke), bar);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
