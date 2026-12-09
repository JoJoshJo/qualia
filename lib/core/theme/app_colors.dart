import 'package:flutter/material.dart';

/// Qualia palette (60-30-10). Source: .brain/DESIGN.md
abstract final class AppColors {
  // 60% — backgrounds
  static const base = Color(0xFF1B2A41);
  // 30% — cards, sections
  static const surface = Color(0xFF2E4459);
  // 10% — active items, primary buttons, progress
  static const accent = Color(0xFFD9B26F);

  static const text = Color(0xFFF4EFE6);
  static const mist = Color(0xFFCCD6E0);
  static const ring = Color(0xFF4A6680);

  /// Warm coral for form errors (not in DESIGN.md; chosen to sit with gold).
  static const error = Color(0xFFE8A08A);
  static const subtle = Color(0xFF8A97A8);

  // Gradient stops
  static const goldLight = Color(0xFFF0D08F);
  static const goldDark = Color(0xFFC99A4F);
  static const navyTop = Color(0xFF22344F);
  static const navyBottom = Color(0xFF121D2E);

  // Glass
  static const glassBorder = Color(0x24FFFFFF); // white 14%
  static const glassTop = Color(0x1FFFFFFF); // white 12%
  static const glassBottom = Color(0x08FFFFFF); // white 3%
}
