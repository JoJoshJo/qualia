import 'package:flutter/material.dart';

/// Fixed brand palette (DESIGN.md). Screens should use the theme tokens in
/// [QualiaColors] (`context.colors`) instead; these constants are only for
/// things that look the same in both modes: text on photos, gold blobs,
/// drawn book covers, and the token definitions themselves.
abstract final class AppColors {
  static const navy = Color(0xFF1B2A41);
  static const slate = Color(0xFF2E4459);
  static const gold = Color(0xFFD9B26F);
  static const cream = Color(0xFFF4EFE6);
  static const mist = Color(0xFFCCD6E0);
  static const ring = Color(0xFF4A6680);

  static const goldLight = Color(0xFFF0D08F);
  static const goldDark = Color(0xFFC99A4F);
  static const goldDeep = Color(0xFFA87A35);

  static const navyTop = Color(0xFF22344F);
  static const navyBottom = Color(0xFF121D2E);

  static const creamTop = Color(0xFFFBF8F2);
  static const creamBottom = Color(0xFFECE4D6);

  /// Text on photos keeps light colours in both modes.
  static const onPhoto = cream;
  static const onPhotoSecondary = mist;
}
