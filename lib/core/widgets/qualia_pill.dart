import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Glass pill; when [active], gold gradient with on-gold text.
class QualiaPill extends StatelessWidget {
  const QualiaPill({super.key, required this.label, this.active = false, this.onTap});

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(20);
    return Semantics(
      button: onTap != null,
      selected: active,
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: shape,
                gradient: active ? c.gold : null,
                color: active ? null : c.glassFill,
                border: Border.all(color: active ? Colors.transparent : c.glassBorder),
              ),
              child: Text(
                label,
                style: AppText.body(
                  size: 12,
                  weight: active ? FontWeight.w500 : FontWeight.w400,
                  color: active ? c.onAccent : c.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
