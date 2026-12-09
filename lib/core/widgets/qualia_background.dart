import 'package:flutter/material.dart';

import '../theme/app_gradients.dart';

/// Navy gradient with a gold glow (top-right) and slate glow (bottom-left).
class QualiaBackground extends StatelessWidget {
  const QualiaBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.navy),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.slateGlow),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppGradients.goldGlow),
          child: child,
        ),
      ),
    );
  }
}
