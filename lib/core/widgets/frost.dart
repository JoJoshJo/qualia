import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/qualia_colors.dart';

/// Glass settings in one place.
///
/// Budget: at most 2–3 big blurred surfaces on screen at once (nav bar,
/// mini player, scroll header, a sheet or the player panel). Cards, rows,
/// pills, icon buttons, forms and the journal editor are flat glass, which
/// looks the same over the smooth page gradient and costs nothing.
abstract final class Glass {
  /// The single switch for cheap glass everywhere (no blur, nearly opaque
  /// fills). Flutter can't tell a low-end phone on its own, so flip this
  /// for a low-end build if needed.
  static const blurEnabled = true;

  /// Big surfaces: sheets, headers, player panel.
  static const sigma = 16.0;

  /// Small pieces: search bars, pills on photos.
  static const sigmaSmall = 12.0;

  /// Real blur, unless it's switched off, motion is reduced (the cheaper
  /// fallback) or high contrast is on (solid reads better).
  static bool blurs(BuildContext context) =>
      blurEnabled && !MediaQuery.disableAnimationsOf(context) && !MediaQuery.highContrastOf(context);
}

/// A frosted surface: blur + tint, or a nearly opaque fill when [Glass.blurs]
/// is false.
class Frost extends StatelessWidget {
  const Frost({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.shape = BoxShape.rectangle,
    this.sigma = Glass.sigma,
    this.tint,
    this.solidTint,
    this.border,
    this.grouped = false,
    this.padding,
  });

  /// Pills on photos: dark tint in both modes, smaller blur, shared backdrop.
  const Frost.onPhoto({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  })  : shape = BoxShape.rectangle,
        sigma = Glass.sigmaSmall,
        tint = QualiaColors.frostPhoto,
        solidTint = QualiaColors.frostPhotoSolid,
        border = const Border.fromBorderSide(BorderSide(color: Color(0x33FFFFFF))),
        grouped = true;

  final Widget child;
  final BorderRadius borderRadius;
  final BoxShape shape;
  final double sigma;

  /// Defaults to the theme's [QualiaColors.frost] / [QualiaColors.frostSolid].
  final Color? tint;
  final Color? solidTint;

  /// Defaults to a 1 px glass border; pass [Border()] for none.
  final BoxBorder? border;

  /// Share one backdrop read with other grouped frosts under a
  /// [BackdropGroup] (cheap for many small pieces, e.g. pills on photos).
  final bool grouped;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final blur = Glass.blurs(context);
    final circle = shape == BoxShape.circle;
    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: blur ? (tint ?? c.frost) : (solidTint ?? c.frostSolid),
        shape: shape,
        borderRadius: circle ? null : borderRadius,
        border: border ?? Border.all(color: c.glassBorder),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
    if (blur) {
      final filter = ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
      content = grouped && BackdropGroup.of(context) != null
          ? BackdropFilter.grouped(filter: filter, child: content)
          : BackdropFilter(filter: filter, child: content);
    }
    return circle ? ClipOval(child: content) : ClipRRect(borderRadius: borderRadius, child: content);
  }
}

/// Blurs what's behind [child] when [Glass.blurs]; otherwise just [child]
/// (the caller switches to a solid fill). For surfaces with their own
/// decoration, like the nav bar and mini player.
class BlurIf extends StatelessWidget {
  const BlurIf({super.key, required this.child, this.sigma = Glass.sigma});

  final Widget child;
  final double sigma;

  @override
  Widget build(BuildContext context) => Glass.blurs(context)
      ? BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: child)
      : child;
}

/// Frosted search bar (journal, admin members).
class FrostSearchField extends StatelessWidget {
  const FrostSearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Frost(
      borderRadius: BorderRadius.circular(24),
      sigma: Glass.sigmaSmall,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: c.text),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.textSecondary),
          prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
          filled: false,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}
