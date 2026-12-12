import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'frost.dart';

/// Wraps a vertical scroll view: once it scrolls past [startAt], a frosted
/// bar fades in behind the status bar (and the back button, on detail
/// pages), with an optional [title]. Nothing is drawn while it's hidden.
class FrostHeaderScope extends StatefulWidget {
  const FrostHeaderScope({
    super.key,
    required this.child,
    this.title,
    this.barHeight = 52,
    this.startAt = 4,
  });

  final Widget child;
  final String? title;

  /// Height under the status bar.
  final double barHeight;

  /// Scroll offset where the fade starts (later for full-bleed photos).
  final double startAt;

  static const fadeDistance = 36.0;

  @override
  State<FrostHeaderScope> createState() => _FrostHeaderScopeState();
}

class _FrostHeaderScopeState extends State<FrostHeaderScope> {
  final _shown = ValueNotifier<double>(0);

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _shown.value = ((n.metrics.pixels - widget.startAt) / FrostHeaderScope.fadeDistance).clamp(0.0, 1.0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top + widget.barHeight,
            child: ValueListenableBuilder<double>(
              valueListenable: _shown,
              builder: (context, t, _) => t == 0
                  ? const SizedBox.shrink()
                  : Opacity(
                      opacity: t,
                      child: AbsorbPointer(
                        child: Frost(
                          key: const ValueKey('frost-header'),
                          border: Border(bottom: BorderSide(color: context.colors.glassBorder)),
                          child: Padding(
                            padding: EdgeInsets.only(top: top),
                            child: Center(
                              child: widget.title == null
                                  ? null
                                  : Semantics(
                                      // The page heading already says it.
                                      excludeSemantics: true,
                                      child: Text(
                                        widget.title!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.body(size: 15, weight: FontWeight.w600),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
