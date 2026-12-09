import 'package:flutter/material.dart';

/// Gradients that are the same in both modes. Theme-dependent gradients
/// (background, gold, glass) live in `context.colors`.
abstract final class AppGradients {
  /// Dark fade at the bottom of photo cards, for light text (both modes).
  static const photoScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x001B2A41), Color(0xD91B2A41)],
    stops: [0.35, 1],
  );
}
