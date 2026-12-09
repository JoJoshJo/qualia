import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Primary button: gold gradient, radius 24, soft gold shadow.
/// Dark: #F0D08F → #C99A4F with navy text. Light: #C99A4F → #A87A35, cream text.
class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Full width, 52 high (login / onboarding style).
  final bool expand;

  /// Shows a spinner and ignores taps.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(expand ? 26 : 24);
    final content = loading
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: c.onAccent),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppText.body(
                  size: expand ? 15 : 14,
                  weight: FontWeight.w600,
                  color: c.onAccent,
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null ? 0.45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: c.gold,
            borderRadius: radius,
            boxShadow: [BoxShadow(color: c.goldShadow, blurRadius: 30, offset: const Offset(0, 10))],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: radius,
              child: SizedBox(
                width: expand ? double.infinity : null,
                height: expand ? 52 : null,
                child: Padding(
                  padding: expand
                      ? EdgeInsets.zero
                      : const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                  child: Center(widthFactor: 1, heightFactor: 1, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
