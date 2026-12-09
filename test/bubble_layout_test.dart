import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/features/onboarding/data/interests.dart';
import 'package:qualia/features/onboarding/ui/bubble_layout.dart';

void main() {
  // Phone-ish picker areas: small, typical, tall.
  for (final area in const [Size(330, 380), Size(350, 470), Size(390, 560)]) {
    test('bubbles fit and do not overlap in $area', () {
      const gap = 15.0;
      final layout = packBubbles([for (final i in kInterests) i.weight], area, gap: gap);
      expect(layout, hasLength(kInterests.length));

      for (final b in layout) {
        expect(b.center.dx - b.radius, greaterThanOrEqualTo(-0.01));
        expect(b.center.dy - b.radius, greaterThanOrEqualTo(-0.01));
        expect(b.center.dx + b.radius, lessThanOrEqualTo(area.width + 0.01));
        expect(b.center.dy + b.radius, lessThanOrEqualTo(area.height + 0.01));
      }
      for (var i = 0; i < layout.length; i++) {
        for (var j = i + 1; j < layout.length; j++) {
          final d = (layout[i].center - layout[j].center).distance;
          // Allow a little slack from the iterative solver.
          expect(d, greaterThan(layout[i].radius + layout[j].radius + gap * 0.5),
              reason: '${kInterests[i].label} vs ${kInterests[j].label}');
        }
      }
    });
  }
}
