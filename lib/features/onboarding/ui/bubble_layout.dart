import 'dart:math' as math;
import 'dart:ui';

/// Positions circles of the given relative [weights] inside [area] without
/// overlapping, clustered toward the middle. Deterministic for a given input.
///
/// Returns the centre and radius of each circle, in input order.
List<({Offset center, double radius})> packBubbles(
  List<double> weights,
  Size area, {
  double fill = 0.5,
  double gap = 14,
  int iterations = 320,
}) {
  final n = weights.length;
  if (n == 0 || area.isEmpty) return const [];

  // Scale so the circles cover roughly [fill] of the area.
  final weightSq = weights.fold<double>(0, (s, w) => s + w * w);
  var scale = math.sqrt(fill * area.width * area.height / (math.pi * weightSq));
  final maxWeight = weights.reduce(math.max);
  scale = math.min(scale, area.shortestSide * 0.24 / maxWeight); // cap the biggest
  final radii = [for (final w in weights) w * scale];

  // Start on a golden-angle spiral around the centre.
  final c = area.center(Offset.zero);
  final spread = area.shortestSide * 0.12;
  final pos = [
    for (var i = 0; i < n; i++)
      c +
          Offset(math.cos(i * 2.39996), math.sin(i * 2.39996) * area.height / area.width) *
              (spread * math.sqrt(i + 0.6)),
  ];

  Offset clamp(Offset p, double r) => Offset(
        p.dx.clamp(r, math.max(r, area.width - r)),
        p.dy.clamp(r, math.max(r, area.height - r)),
      );

  for (var it = 0; it < iterations; it++) {
    // Gentle pull to the centre for the first part, then settle.
    if (it < iterations * 0.7) {
      for (var i = 0; i < n; i++) {
        pos[i] += (c - pos[i]) * 0.02;
      }
    }
    // Push apart any overlapping pair.
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final d = pos[j] - pos[i];
        final dist = d.distance;
        final minDist = radii[i] + radii[j] + gap;
        if (dist < minDist) {
          final dir = dist == 0 ? Offset(math.cos(i + j * 1.0), math.sin(i + j * 1.0)) : d / dist;
          final push = (minDist - dist) / 2;
          pos[i] -= dir * push;
          pos[j] += dir * push;
        }
      }
    }
    for (var i = 0; i < n; i++) {
      pos[i] = clamp(pos[i], radii[i]);
    }
  }

  return [for (var i = 0; i < n; i++) (center: pos[i], radius: radii[i])];
}
