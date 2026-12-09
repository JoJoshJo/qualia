import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../data/interests.dart';
import 'bubble_picker.dart';

class InterestsStep extends StatelessWidget {
  const InterestsStep({super.key, required this.selected, required this.onToggle});

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final count = selected.length;
    final remaining = kMinInterests - count;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What draws you in?', style: AppText.display(size: 32)),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              remaining > 0
                  ? 'Pick at least $kMinInterests. $remaining more to go.'
                  : '$count selected. Pick as many as you like.',
              key: ValueKey(count),
              style: AppText.body(
                size: 14,
                color: remaining > 0 ? AppColors.mist : AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: BubblePicker(options: kInterests, selected: selected, onToggle: onToggle),
          ),
        ],
      ),
    );
  }
}
