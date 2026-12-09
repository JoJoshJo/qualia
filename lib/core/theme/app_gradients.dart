import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppGradients {
  /// Gold gradient for primary buttons and active pills.
  static const gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.goldLight, AppColors.goldDark],
  );

  /// Horizontal gold for progress bars.
  static const goldProgress = LinearGradient(
    colors: [AppColors.goldDark, AppColors.goldLight],
  );

  /// Base navy background (170deg in the mockups).
  static const navy = LinearGradient(
    begin: Alignment(-0.17, -1),
    end: Alignment(0.17, 1),
    colors: [AppColors.navyTop, AppColors.base, AppColors.navyBottom],
    stops: [0, 0.45, 1],
  );

  /// Soft gold glow from the top-right corner.
  static const goldGlow = RadialGradient(
    center: Alignment(0.6, -1),
    radius: 1.0,
    colors: [Color(0x47D9B26F), Color(0x00D9B26F)], // rgba(217,178,111,.28)
    stops: [0, 0.55],
  );

  /// Slate glow from the bottom-left.
  static const slateGlow = RadialGradient(
    center: Alignment(-1, 1),
    radius: 0.9,
    colors: [Color(0x8C4A6680), Color(0x004A6680)], // rgba(74,102,128,.55)
    stops: [0, 0.6],
  );

  /// Glass card fill: white 12% → 3%.
  static const glass = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [AppColors.glassTop, AppColors.glassBottom],
  );

  /// Dark scrim at the bottom of photo cards, for text.
  static const photoScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x001B2A41), Color(0xD91B2A41)],
    stops: [0.35, 1],
  );
}
