import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../data/interests.dart';
import 'bubble_layout.dart';

/// Floating circles of different sizes that drift slowly; tap to select.
/// Drift stops when the system asks to reduce motion.
class BubblePicker extends StatefulWidget {
  const BubblePicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onToggle,
  });

  final List<Interest> options;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  State<BubblePicker> createState() => _BubblePickerState();
}

class _BubblePickerState extends State<BubblePicker> with SingleTickerProviderStateMixin {
  // One slow loop; each bubble uses whole-number multiples so it stays seamless.
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );
  bool _reduceMotion = false;

  Size? _layoutSize;
  List<({Offset center, double radius})> _layout = const [];

  static const _amplitude = 6.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _drift
        ..stop()
        ..value = 0;
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  List<({Offset center, double radius})> _layoutFor(Size size) {
    if (size != _layoutSize) {
      _layoutSize = size;
      _layout = packBubbles(
        [for (final o in widget.options) o.weight],
        size,
        gap: _amplitude * 2.5,
      );
    }
    return _layout;
  }

  Offset _driftOffset(int i, double t) {
    if (_reduceMotion) return Offset.zero;
    final phase = i * 0.137;
    final kx = 1 + i % 2;
    final ky = 1 + i % 3;
    return Offset(
      math.sin(2 * math.pi * (t * kx + phase)),
      math.cos(2 * math.pi * (t * ky + phase * 1.7)),
    ) * _amplitude;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _layoutFor(constraints.biggest);
        final bubbles = [
          for (var i = 0; i < widget.options.length; i++)
            _Bubble(
              label: widget.options[i].label,
              selected: widget.selected.contains(widget.options[i].label),
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onToggle(widget.options[i].label);
              },
            ),
        ];
        return AnimatedBuilder(
          animation: _drift,
          builder: (context, _) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < layout.length; i++)
                  Positioned(
                    left: layout[i].center.dx - layout[i].radius,
                    top: layout[i].center.dy - layout[i].radius,
                    width: layout[i].radius * 2,
                    height: layout[i].radius * 2,
                    child: Transform.translate(
                      offset: _driftOffset(i, _drift.value),
                      child: bubbles[i],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = Motion.reduced(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 260);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: AnimatedScale(
        duration: duration,
        curve: Curves.easeOutBack,
        // No pop with reduce motion: the gold fill shows it's picked.
        scale: selected && !reduce ? 1.06 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: selected ? context.colors.gold : context.colors.glass,
              color: selected ? null : context.colors.glassFill,
              border: Border.all(
                color: selected ? context.colors.highlightBorder : context.colors.glassBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected ? context.colors.goldShadow : context.colors.goldShadow.withValues(alpha: 0),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: selected ? context.colors.onAccent : context.colors.text,
                    ),
                    child: Text(label, maxLines: 1),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
