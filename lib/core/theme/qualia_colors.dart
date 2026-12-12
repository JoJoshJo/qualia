import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Every colour a screen needs, for dark and light mode.
/// Specs: DESIGN.md and design/mockups/qualia-light-dark.html.
///
/// Read with `context.colors`. Lerps, so a theme change crossfades.
@immutable
class QualiaColors extends ThemeExtension<QualiaColors> {
  const QualiaColors({
    required this.brightness,
    required this.base,
    required this.surface,
    required this.text,
    required this.textSecondary,
    required this.textSubtle,
    required this.accent,
    required this.onAccent,
    required this.error,
    required this.glassFill,
    required this.glassBorder,
    required this.highlightBorder,
    required this.track,
    required this.goldShadow,
    required this.background,
    required this.goldGlow,
    required this.slateGlow,
    required this.gold,
    required this.goldProgress,
    required this.glass,
    required this.glassShadow,
    required this.navTint,
    required this.frost,
    required this.frostSolid,
    required this.warning,
  });

  final Brightness brightness;

  /// Page colour behind everything (detail headers fade into it).
  final Color base;

  /// Dialogs, sheets, snackbars.
  final Color surface;

  final Color text;
  final Color textSecondary;
  final Color textSubtle;

  /// Gold for labels, icons and the active tab.
  final Color accent;

  /// Text / icons on the gold gradient.
  final Color onAccent;
  final Color error;

  /// Flat glass: pills, inputs, small buttons.
  final Color glassFill;
  final Color glassBorder;

  /// Gold border for selected / "today" items.
  final Color highlightBorder;

  /// Empty part of progress bars.
  final Color track;
  final Color goldShadow;

  final LinearGradient background;
  final RadialGradient goldGlow;
  final RadialGradient slateGlow;
  final LinearGradient gold;
  final LinearGradient goldProgress;

  /// Glass card fill.
  final LinearGradient glass;
  final List<BoxShadow> glassShadow;

  /// Extra tint under the floating nav bar's blur.
  final Color navTint;

  /// Frosted surfaces (sheets, headers, player panel, search): the tint
  /// over a real blur. Strong enough that text keeps its contrast whatever
  /// is behind.
  final Color frost;

  /// The same surface without blur (reduce motion, high contrast, or blur
  /// switched off): nearly opaque instead.
  final Color frostSolid;

  /// Needs attention soon (a report waiting more than 12 hours).
  final Color warning;

  /// Small frosted pills on photos: always dark, in both modes, because the
  /// text on photos is light.
  static const frostPhoto = Color(0x611B2A41);
  static const frostPhotoSolid = Color(0xC71B2A41);

  /// Behind the blob when an image is missing: navy in both modes, so the
  /// gold blob reads the same everywhere.
  static const placeholderCover = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22344F), Color(0xFF121D2E)],
  );

  bool get isDark => brightness == Brightness.dark;

  static const dark = QualiaColors(
    brightness: Brightness.dark,
    base: AppColors.navy,
    surface: AppColors.slate,
    text: AppColors.cream,
    textSecondary: AppColors.mist,
    textSubtle: Color(0xFF8A97A8),
    accent: AppColors.gold,
    onAccent: AppColors.navy,
    error: Color(0xFFE8A08A),
    glassFill: Color(0x14FFFFFF),
    glassBorder: Color(0x24FFFFFF),
    highlightBorder: Color(0x99D9B26F),
    track: Color(0x1AFFFFFF),
    goldShadow: Color(0x59D9B26F),
    background: LinearGradient(
      begin: Alignment(-0.17, -1),
      end: Alignment(0.17, 1),
      colors: [AppColors.navyTop, AppColors.navy, AppColors.navyBottom],
      stops: [0, 0.45, 1],
    ),
    goldGlow: RadialGradient(
      center: Alignment(0.6, -1),
      radius: 1.0,
      colors: [Color(0x47D9B26F), Color(0x00D9B26F)],
      stops: [0, 0.55],
    ),
    slateGlow: RadialGradient(
      center: Alignment(-1, 1),
      radius: 0.9,
      colors: [Color(0x8C4A6680), Color(0x004A6680)],
      stops: [0, 0.6],
    ),
    gold: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.goldLight, AppColors.goldDark],
    ),
    goldProgress: LinearGradient(colors: [AppColors.goldDark, AppColors.goldLight]),
    glass: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0x1FFFFFFF), Color(0x08FFFFFF)],
    ),
    glassShadow: [BoxShadow(color: Color(0x00000000), blurRadius: 24, offset: Offset(0, 8))],
    navTint: Color(0x331B2A41),
    frost: Color(0xA61E2E45),
    frostSolid: Color(0xF5223450),
    warning: Color(0xFFE3A03C),
  );

  static const light = QualiaColors(
    brightness: Brightness.light,
    base: AppColors.cream,
    surface: AppColors.creamTop,
    text: AppColors.navy,
    textSecondary: AppColors.ring,
    textSubtle: Color(0xFF6E8296),
    accent: AppColors.goldDeep,
    onAccent: AppColors.creamTop,
    error: Color(0xFFB2533B),
    glassFill: Color(0x99FFFFFF),
    glassBorder: Color(0x141B2A41),
    highlightBorder: Color(0xB3A87A35),
    track: Color(0x141B2A41),
    goldShadow: Color(0x4DA87A35),
    background: LinearGradient(
      begin: Alignment(-0.17, -1),
      end: Alignment(0.17, 1),
      colors: [AppColors.creamTop, AppColors.cream, AppColors.creamBottom],
      stops: [0, 0.5, 1],
    ),
    goldGlow: RadialGradient(
      center: Alignment(0.6, -1),
      radius: 1.0,
      colors: [Color(0x4DD9B26F), Color(0x00D9B26F)],
      stops: [0, 0.55],
    ),
    slateGlow: RadialGradient(
      center: Alignment(-1, 1),
      radius: 0.9,
      colors: [Color(0x244A6680), Color(0x004A6680)],
      stops: [0, 0.6],
    ),
    gold: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.goldDark, AppColors.goldDeep],
    ),
    goldProgress: LinearGradient(colors: [AppColors.goldDeep, AppColors.goldDark]),
    glass: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xBFFFFFFF), Color(0x73FFFFFF)],
    ),
    glassShadow: [BoxShadow(color: Color(0x141B2A41), blurRadius: 24, offset: Offset(0, 8))],
    navTint: Color(0x1AFFFFFF),
    frost: Color(0xBDFBF8F2),
    frostSolid: Color(0xF7FBF8F2),
    warning: Color(0xFFE3A03C),
  );

  @override
  QualiaColors copyWith() => this;

  @override
  QualiaColors lerp(covariant QualiaColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return QualiaColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      base: c(base, other.base),
      surface: c(surface, other.surface),
      text: c(text, other.text),
      textSecondary: c(textSecondary, other.textSecondary),
      textSubtle: c(textSubtle, other.textSubtle),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      error: c(error, other.error),
      glassFill: c(glassFill, other.glassFill),
      glassBorder: c(glassBorder, other.glassBorder),
      highlightBorder: c(highlightBorder, other.highlightBorder),
      track: c(track, other.track),
      goldShadow: c(goldShadow, other.goldShadow),
      background: LinearGradient.lerp(background, other.background, t)!,
      goldGlow: RadialGradient.lerp(goldGlow, other.goldGlow, t)!,
      slateGlow: RadialGradient.lerp(slateGlow, other.slateGlow, t)!,
      gold: LinearGradient.lerp(gold, other.gold, t)!,
      goldProgress: LinearGradient.lerp(goldProgress, other.goldProgress, t)!,
      glass: LinearGradient.lerp(glass, other.glass, t)!,
      glassShadow: BoxShadow.lerpList(glassShadow, other.glassShadow, t)!,
      navTint: c(navTint, other.navTint),
      frost: c(frost, other.frost),
      frostSolid: c(frostSolid, other.frostSolid),
      warning: c(warning, other.warning),
    );
  }
}

extension QualiaColorsContext on BuildContext {
  /// The current theme's colour tokens.
  QualiaColors get colors =>
      Theme.of(this).extension<QualiaColors>() ?? QualiaColors.dark;
}
