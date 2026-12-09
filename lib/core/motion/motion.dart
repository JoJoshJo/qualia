import 'package:flutter/widgets.dart';

/// Motion tokens from DESIGN.md → Transitions: 250–450 ms, ease-out.
abstract final class Motion {
  static const short = Duration(milliseconds: 250);
  static const medium = Duration(milliseconds: 350);
  static const long = Duration(milliseconds: 450);

  static const curve = Curves.easeOutCubic;

  /// True when the system asks to reduce motion: use plain fades only.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}
