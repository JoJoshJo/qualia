import 'package:flutter/material.dart';

import '../theme/qualia_colors.dart';

/// Page background: navy (dark) or cream (light) gradient with a gold glow
/// from the top corner and a slate glow from the bottom.
class QualiaBackground extends StatelessWidget {
  const QualiaBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: c.background),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: c.slateGlow),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: c.goldGlow),
          child: child,
        ),
      ),
    );
  }
}
