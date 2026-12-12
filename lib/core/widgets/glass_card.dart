import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/qualia_colors.dart';
import 'frost.dart';

/// Glass card. Dark: white 12% → 3%, white 14% border. Light: white
/// 75% → 45%, navy 8% border, soft navy shadow.
///
/// Flat by default (no blur): cards and rows sit on the smooth page
/// gradient, where a blur shows nothing but costs a full pass each. Pass
/// [blur] only for a card over a photo; see [Glass] for the budget.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 0,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;

  /// Override the border (e.g. gold for "today" rows).
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(radius);
    // A tappable card is its own node for screen readers, so buttons
    // inside it (e.g. a play icon) keep their own action.
    return Semantics(
      container: onTap != null,
      child: DecoratedBox(
        // Shadow sits outside the clip.
        decoration: BoxDecoration(borderRadius: shape, boxShadow: c.glassShadow),
        child: ClipRRect(
          borderRadius: shape,
          child: _maybeBlur(
            context,
            Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: c.glass,
                  borderRadius: shape,
                  border: Border.all(color: borderColor ?? c.glassBorder),
                ),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: shape,
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _maybeBlur(BuildContext context, Widget child) => blur > 0 && Glass.blurs(context)
      ? BackdropFilter(filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: child)
      : child;
}
