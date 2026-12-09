import 'dart:math' as math;
import 'dart:ui';

/// Verlet rope ported from design/mockups/qualia-pull-cord.html.
/// Point 0 is pinned to [anchor]; the last point is where the bulb hangs.
/// One [step] is one 60 Hz frame of the prototype.
class RopePhysics {
  RopePhysics({this.anchor = Offset.zero}) {
    for (var i = 0; i < count; i++) {
      final p = anchor + Offset(0, i * segment);
      _pos.add(p);
      _prev.add(p);
    }
  }

  static const count = 14;
  static const segment = 13.0;
  static const damping = 0.965;
  static const gravity = 0.35;
  static const passes = 20;

  /// Pull further than this (px below rest) and release to toggle.
  static const toggleThreshold = 38.0;
  static const minPull = -10.0;
  static const maxPullDistance = 60.0;

  /// Horizontal finger movement is damped by this factor.
  static const dragXFactor = 0.5;

  /// The bulb sits this far below the cap point; hit radius around it.
  static const bulbCenterDrop = 18.0;
  static const hitRadius = 34.0;

  final Offset anchor;
  final List<Offset> _pos = [];
  final List<Offset> _prev = [];

  Offset? _grab;
  Offset _grabOffset = Offset.zero;
  double _maxPull = 0;

  /// 0..1 warm glow while pulling; decays each frame.
  double glow = 0;

  List<Offset> get points => List.unmodifiable(_pos);
  Offset get bulb => _pos.last;
  bool get dragging => _grab != null;
  double get restY => anchor.dy + (count - 1) * segment;
  double get maxPull => _maxPull;

  /// Bulb angle (radians) from the 4th-last point, as in the prototype.
  double get angle {
    final b = _pos.last;
    final pre = _pos[count - 4];
    return math.atan2(b.dx - pre.dx, b.dy - pre.dy);
  }

  bool hits(Offset p) =>
      (p - (bulb + const Offset(0, bulbCenterDrop))).distance < hitRadius;

  /// Nudge the bulb sideways (it swings and settles).
  void kick(double dx) => _prev[count - 1] = _pos[count - 1] - Offset(dx, 0);

  void startDrag(Offset pointer) {
    _grabOffset = bulb - pointer;
    _maxPull = 0;
    _grab = bulb;
  }

  void dragTo(Offset pointer) {
    if (_grab == null) return;
    final target = pointer + _grabOffset;
    final x = anchor.dx + (target.dx - anchor.dx) * dragXFactor;
    final y = target.dy.clamp(restY + minPull, restY + maxPullDistance);
    _grab = Offset(x, y);
    _maxPull = math.max(_maxPull, y - restY);
    glow = math.min(1, _maxPull / 45);
  }

  /// Let go. Returns true when the pull was long enough to toggle; otherwise
  /// the bulb springs back with a small swing ([swingRight] picks the side).
  bool release({bool swingRight = true}) {
    if (_grab == null) return false;
    _grab = null;
    final toggled = shouldToggle(_maxPull);
    if (!toggled) kick(swingRight ? 7 : -7);
    return toggled;
  }

  static bool shouldToggle(double pull) => pull > toggleThreshold;

  void step() {
    glow *= 0.9;
    for (var i = 1; i < count; i++) {
      final v = (_pos[i] - _prev[i]) * damping;
      _prev[i] = _pos[i];
      _pos[i] = _pos[i] + v + const Offset(0, gravity);
    }
    final grab = _grab;
    if (grab != null) _pin(grab);
    for (var k = 0; k < passes; k++) {
      _pos[0] = anchor;
      for (var i = 0; i < count - 1; i++) {
        final a = _pos[i], b = _pos[i + 1];
        final d = b - a;
        final dist = d.distance;
        if (dist == 0) continue;
        final diff = (dist - segment) / dist * 0.5;
        final move = d * diff;
        if (i > 0) _pos[i] = a + move;
        _pos[i + 1] = b - move;
      }
      if (grab != null) _pin(grab);
    }
  }

  void _pin(Offset p) {
    _pos[count - 1] = p;
    _prev[count - 1] = p;
  }

  /// True once the rope has stopped moving and nothing is glowing.
  bool get settled {
    if (dragging || glow > 0.01) return false;
    for (var i = 1; i < count; i++) {
      if ((_pos[i] - _prev[i]).distanceSquared > 0.0004) return false;
    }
    return true;
  }
}
