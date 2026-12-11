import 'package:flutter/material.dart';

import 'motion.dart';

/// Hero tags, one place so list and detail always agree.
abstract final class HeroTags {
  static String episode(String id) => 'cover/episode/$id';
  static String audio(String id) => 'cover/audio/$id';
  static String book(String id) => 'cover/book/$id';
  static String sound(String id) => 'cover/sound/$id';
  static const breathe = 'cover/breathe';
  static const sleep = 'cover/sleep';

  /// Meditate menu bubbles ↔ their section headers.
  static const menuSounds = 'menu/sounds';
  static const menuStan = 'menu/stan';
  static const menuPlan = 'menu/plan';
  static const planCard = 'plan/card';

  /// Mini player ↔ full player.
  static const player = 'cover/player';
}

/// A cover image that grows from a list into a detail page.
///
/// The corner radius animates between the two sides, so a rounded thumbnail
/// smoothly becomes a full-bleed header. Reduce motion: no flight; the page
/// fades in instead.
class HeroCover extends StatelessWidget {
  const HeroCover({
    super.key,
    required this.tag,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.shape = BoxShape.rectangle,
    this.clip = true,
  });

  final Object tag;
  final Widget child;
  final BorderRadius borderRadius;

  /// Off for children that draw their own shape and glow (the gold blob).
  final bool clip;

  /// Circle covers (quick bubbles) morph into rounded rectangles.
  final BoxShape shape;

  BorderRadius _radiusFor(Size size) => shape == BoxShape.circle
      ? BorderRadius.circular(size.shortestSide / 2)
      : borderRadius;

  @override
  Widget build(BuildContext context) {
    final clipped = !clip
        ? child
        : LayoutBuilder(
            builder: (context, c) => ClipRRect(
              borderRadius: _radiusFor(c.biggest),
              child: child,
            ),
          );
    if (Motion.reduced(context)) return clipped;

    return Hero(
      tag: tag,
      flightShuttleBuilder: _shuttle,
      child: clipped,
    );
  }

  static Widget _shuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromContext,
    BuildContext toContext,
  ) {
    final from = fromContext.findAncestorWidgetOfExactType<HeroCover>();
    final to = toContext.findAncestorWidgetOfExactType<HeroCover>();
    final fromSize = (fromContext.findRenderObject() as RenderBox?)?.size ?? Size.zero;
    final toSize = (toContext.findRenderObject() as RenderBox?)?.size ?? Size.zero;
    // `animation` runs 0→1 on push and 1→0 on pop, always from the
    // pushed-route side's point of view.
    final push = direction == HeroFlightDirection.push;
    final startRadius = (push ? from : to)?._radiusFor(push ? fromSize : toSize) ?? BorderRadius.zero;
    final endRadius = (push ? to : from)?._radiusFor(push ? toSize : fromSize) ?? BorderRadius.zero;
    final destination = (push ? to : from)?.child ?? const SizedBox.shrink();

    if (to?.clip == false || from?.clip == false) return destination;

    final curved = CurvedAnimation(parent: animation, curve: Motion.curve);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => ClipRRect(
        borderRadius: BorderRadius.lerp(startRadius, endRadius, curved.value)!,
        child: child,
      ),
      child: destination,
    );
  }
}
