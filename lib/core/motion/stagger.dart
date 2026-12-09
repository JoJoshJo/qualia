import 'package:flutter/material.dart';

import 'motion.dart';

/// Plays one staggered fade-and-rise for the [StaggerItem]s below it, the
/// first time it is built. Items built later (scrolled into view, rebuilt)
/// show at once, so the entrance never replays.
class StaggerScope extends StatefulWidget {
  const StaggerScope({super.key, required this.child});

  final Widget child;

  /// Delay between items, and how many items get their own delay.
  static const step = Duration(milliseconds: 55);
  static const maxStaggered = 8;
  static const itemDuration = Duration(milliseconds: 400);

  @override
  State<StaggerScope> createState() => _StaggerScopeState();
}

class _StaggerScopeState extends State<StaggerScope> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: StaggerScope.itemDuration + StaggerScope.step * StaggerScope.maxStaggered,
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _StaggerData(animation: _c, child: widget.child);
}

class _StaggerData extends InheritedWidget {
  const _StaggerData({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_StaggerData old) => old.animation != animation;
}

/// One list item in a [StaggerScope]. [index] sets its place in the stagger.
/// Reduce motion: fade only, no rise.
class StaggerItem extends StatelessWidget {
  const StaggerItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const _rise = 18.0;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_StaggerData>();
    if (scope == null) return child;

    final total = (StaggerScope.itemDuration +
            StaggerScope.step * StaggerScope.maxStaggered)
        .inMilliseconds;
    final start = StaggerScope.step.inMilliseconds *
        index.clamp(0, StaggerScope.maxStaggered) /
        total;
    final end = start + StaggerScope.itemDuration.inMilliseconds / total;
    final curved = CurvedAnimation(
      parent: scope.animation,
      curve: Interval(start, end.clamp(0, 1), curve: Motion.curve),
    );
    final reduced = Motion.reduced(context);

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final v = curved.value;
        return Opacity(
          opacity: v,
          child: reduced
              ? child
              : Transform.translate(offset: Offset(0, (1 - v) * _rise), child: child),
        );
      },
      child: child,
    );
  }
}
