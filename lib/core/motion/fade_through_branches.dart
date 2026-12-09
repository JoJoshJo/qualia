import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'motion.dart';

/// Tab container for go_router's StatefulShellRoute: keeps every tab alive
/// and switches with a fade-through. The old tab fades out and shrinks
/// slightly, then the new one fades in and settles from 96% scale.
/// Reduce motion: a plain cross-fade.
///
/// The new tab takes taps immediately; only hidden tabs ignore pointers.
/// Heroes are enabled only in the visible tab, so tabs can share hero tags.
class FadeThroughBranches extends StatefulWidget {
  const FadeThroughBranches({super.key, required this.currentIndex, required this.children});

  final int currentIndex;
  final List<Widget> children;

  @override
  State<FadeThroughBranches> createState() => _FadeThroughBranchesState();
}

class _FadeThroughBranchesState extends State<FadeThroughBranches>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.medium,
    value: 1,
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed && _previous != null) {
        setState(() => _previous = null);
      }
    });

  int? _previous;

  // Fade-through split: outgoing uses the first 35%, incoming the rest.
  static const _outEnd = 0.35;

  @override
  void didUpdateWidget(FadeThroughBranches old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      _previous = old.currentIndex;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _branch(i, t, reduced),
          ],
        );
      },
    );
  }

  // Same widget structure for every branch in every state, so no tab
  // ever loses its state when it becomes visible or hidden.
  Widget _branch(int i, double t, bool reduced) {
    final isCurrent = i == widget.currentIndex;
    final isPrevious = i == _previous && t < 1;
    final visible = isCurrent || isPrevious;

    var opacity = 1.0;
    var scale = 1.0;
    if (isCurrent && t < 1) {
      final p = reduced
          ? Curves.easeOut.transform(t)
          : Motion.curve.transform(const Interval(_outEnd, 1).transform(t));
      opacity = p;
      scale = reduced ? 1 : lerpDouble(0.96, 1, p)!;
    } else if (isPrevious) {
      final p = reduced
          ? Curves.easeOut.transform(t)
          : Curves.easeOut.transform(const Interval(0, _outEnd).transform(t));
      opacity = 1 - p;
      scale = reduced ? 1 : lerpDouble(1, 0.98, p)!;
    }

    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !isCurrent,
          child: HeroMode(
            enabled: isCurrent,
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(scale: scale, child: widget.children[i]),
            ),
          ),
        ),
      ),
    );
  }
}
