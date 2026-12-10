import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';

/// Waveform-style scrubber from the Player mockup: 46 bars, gold up to the
/// current position. Tap or drag to seek.
class WaveformScrubber extends StatefulWidget {
  const WaveformScrubber({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.seed = 0,
  });

  final Duration position;
  final Duration? duration;
  final ValueChanged<Duration> onSeek;

  /// Varies the bar shape per track.
  final int seed;

  static const bars = 46;

  /// Bar height (px) for bar [i], as in the mockup.
  static double barHeight(int i, int seed) {
    final x = i + seed % 7;
    return 6 + (math.sin(x * 1.7) * 16 + math.cos(x * 0.6) * 6).abs();
  }

  @override
  State<WaveformScrubber> createState() => _WaveformScrubberState();
}

class _WaveformScrubberState extends State<WaveformScrubber> {
  double? _drag;

  double get _progress {
    final d = widget.duration;
    if (_drag != null) return _drag!;
    if (d == null || d.inMilliseconds == 0) return 0;
    return (widget.position.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
  }

  double _fraction(Offset local, double width) => (local.dx / width).clamp(0.0, 1.0);

  void _commit(double f) {
    final d = widget.duration;
    if (d != null) widget.onSeek(d * f);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = widget.duration;
    final shown = d == null ? widget.position : d * _progress;
    return Column(
      children: [
        Semantics(
          slider: true,
          label: 'Position',
          value: '${Format.clock(shown)} of ${d == null ? '--:--' : Format.clock(d)}',
          increasedValue: '15 seconds later',
          decreasedValue: '15 seconds earlier',
          onIncrease: d == null ? null : () => widget.onSeek(shown + const Duration(seconds: 15)),
          onDecrease: d == null ? null : () => widget.onSeek(shown - const Duration(seconds: 15)),
          child: LayoutBuilder(
            builder: (context, box) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (e) => _commit(_fraction(e.localPosition, box.maxWidth)),
              onHorizontalDragStart: (e) =>
                  setState(() => _drag = _fraction(e.localPosition, box.maxWidth)),
              onHorizontalDragUpdate: (e) =>
                  setState(() => _drag = _fraction(e.localPosition, box.maxWidth)),
              onHorizontalDragEnd: (_) {
                final f = _drag;
                setState(() => _drag = null);
                if (f != null) _commit(f);
              },
              onHorizontalDragCancel: () => setState(() => _drag = null),
              child: SizedBox(
                height: 36,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WavePainter(
                    progress: _progress,
                    seed: widget.seed,
                    played: c.gold,
                    rest: c.textSecondary.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(Format.clock(shown), style: AppText.sub(context, size: 11)),
              Text(d == null ? '--:--' : Format.clock(d), style: AppText.sub(context, size: 11)),
            ],
          ),
        ),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.progress, required this.seed, required this.played, required this.rest});

  final double progress;
  final int seed;
  final LinearGradient played;
  final Color rest;

  @override
  void paint(Canvas canvas, Size size) {
    const n = WaveformScrubber.bars;
    const gap = 2.0;
    final w = (size.width - gap * (n - 1)) / n;
    final scale = size.height / 36;
    final gold = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: played.colors,
      ).createShader(Offset.zero & size);
    final grey = Paint()..color = rest;
    for (var i = 0; i < n; i++) {
      final h = math.min(size.height, WaveformScrubber.barHeight(i, seed) * scale);
      final x = i * (w + gap);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, w, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(r, (i + 0.5) / n <= progress ? gold : grey);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.seed != seed || old.rest != rest || old.played != played;
}
