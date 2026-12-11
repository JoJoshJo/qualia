import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Onboarding / quiz progress: gold up to the current step, which is longer.
class ProgressDots extends StatelessWidget {
  const ProgressDots({super.key, required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${step + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == step ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: i <= step ? context.colors.gold : null,
                color: i <= step ? null : context.colors.textSecondary.withValues(alpha: 0.25),
                boxShadow: i == step
                    ? [BoxShadow(color: context.colors.goldShadow, blurRadius: 10)]
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
