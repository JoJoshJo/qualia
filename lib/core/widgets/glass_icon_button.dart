import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Round glass button for back / close actions.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: const Color(0x14FFFFFF),
            shape: const CircleBorder(side: BorderSide(color: AppColors.glassBorder)),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: 44,
                child: Icon(icon, size: 20, color: AppColors.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
