import 'package:flutter/material.dart';

import '../motion/motion.dart';

/// The breathing gold sphere from the mockups (stand-in until the Spline
/// renders exist). Breathes 1 → 1.07 with a slight turn on a 6 s loop;
/// still when reduce motion is on.
class GoldBlob extends StatefulWidget {
  const GoldBlob({super.key, required this.size, this.breathe = true, this.child});

  final double size;
  final bool breathe;
  final Widget? child;

  @override
  State<GoldBlob> createState() => _GoldBlobState();
}

class _GoldBlobState extends State<GoldBlob> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3), // half of the 6 s loop
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GoldBlob oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (!widget.breathe || Motion.reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sphere = Container(
      width: widget.size,
      height: widget.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.36, -0.44),
          radius: 0.9,
          colors: [
            Color(0xFFFFF6DC),
            Color(0xFFF1D39A),
            Color(0xFFD9B26F),
            Color(0xFFA8803F),
            Color(0xFF5C4220),
          ],
          stops: [0, 0.14, 0.38, 0.68, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x40D9B26F),
            blurRadius: widget.size * 0.4,
            offset: Offset(0, widget.size * 0.16),
          ),
        ],
      ),
      child: widget.child,
    );

    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.rotate(
          angle: 0.1 * t,
          child: Transform.scale(scale: 1 + 0.07 * t, child: child),
        );
      },
      child: sphere,
    );
  }
}
