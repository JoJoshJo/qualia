import 'package:flutter/material.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/theme/app_theme.dart';

/// Glass circle with an icon: a Meditate menu bubble, and the same circle at
/// the top of the section it opens (they share a Hero tag).
class MenuBubble extends StatelessWidget {
  const MenuBubble({super.key, required this.icon, required this.heroTag, this.label, this.size});

  final IconData icon;
  /// Null for a copy that shouldn't fly (the drifting menu shows repeats).
  final Object? heroTag;

  /// Shown under the icon in the menu; omitted in section headers.
  final String? label;

  /// Fixed size for headers; the menu sizes it from its slot.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final circle = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: c.glass,
        color: c.glassFill,
        border: Border.all(color: c.glassBorder),
        boxShadow: c.glassShadow,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: c.accent, size: label == null ? box.maxWidth * 0.32 : 22),
              if (label != null) ...[
                const SizedBox(height: 6),
                Text(
                  label!,
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 13, weight: FontWeight.w500, color: c.text)
                      .copyWith(height: 1.2),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    final tag = heroTag;
    final hero = tag == null ? circle : HeroCover(tag: tag, shape: BoxShape.circle, child: circle);
    return size == null ? hero : SizedBox.square(dimension: size, child: hero);
  }
}
