import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/qualia_colors.dart';
import 'frost.dart';

class GlassNavItem {
  const GlassNavItem({required this.icon, required this.activeIcon, required this.label});

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Floating glass bottom bar: gold active icon + dot.
class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  /// Height of the bar itself, so screens can pad their content.
  static const barHeight = 64.0;
  static const margin = 16.0;

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(26);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: margin),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: margin),
        child: ClipRRect(
          borderRadius: shape,
          child: BlurIf(
            sigma: 18,
            child: Container(
              height: barHeight,
              decoration: BoxDecoration(
                gradient: Glass.blurs(context) ? context.colors.glass : null,
                color: Glass.blurs(context) ? context.colors.navTint : context.colors.frostSolid,
                borderRadius: shape,
                border: Border.all(color: context.colors.glassBorder),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavButton(
                        item: items[i],
                        active: i == currentIndex,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.active, required this.onTap});

  final GlassNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                active ? item.activeIcon : item.icon,
                key: ValueKey(active),
                size: 22,
                color: active ? context.colors.accent : context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedScale(
              duration: Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              scale: active ? 1 : 0,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: context.colors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
