import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';

/// Primary button: gold gradient, navy text, radius 24, soft gold shadow.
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
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(expand ? 26 : 24);
    final content = loading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.base),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: AppColors.base),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppText.body(
                  size: expand ? 15 : 14,
                  weight: FontWeight.w600,
                  color: AppColors.base,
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
            gradient: AppGradients.gold,
            borderRadius: radius,
            boxShadow: const [
              BoxShadow(color: Color(0x59D9B26F), blurRadius: 30, offset: Offset(0, 10)),
            ],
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
