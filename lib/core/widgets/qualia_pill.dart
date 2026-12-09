import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';

/// Glass pill; when [active], gold gradient with navy text.
class QualiaPill extends StatelessWidget {
  const QualiaPill({super.key, required this.label, this.active = false, this.onTap});

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
                gradient: active ? AppGradients.gold : null,
                color: active ? null : const Color(0x14FFFFFF),
                border: Border.all(
                  color: active ? Colors.transparent : const Color(0x1FFFFFFF),
                ),
              ),
              child: Text(
                label,
                style: AppText.body(
                  size: 12,
                  weight: active ? FontWeight.w500 : FontWeight.w400,
                  color: active ? AppColors.base : AppColors.mist,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
