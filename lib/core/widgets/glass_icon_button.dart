import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/qualia_colors.dart';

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
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: c.glassFill,
            shape: CircleBorder(side: BorderSide(color: c.glassBorder)),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: 44,
                child: Icon(icon, size: 20, color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
