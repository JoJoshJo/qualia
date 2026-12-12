import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/motion/motion.dart';
import '../../../../core/storage/prefs.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_mode_controller.dart';
import 'pull_cord_painter.dart';
import 'rope_physics.dart';

/// Pull-cord light switch for the Profile tab's top-right corner.
/// Port of design/mockups/qualia-pull-cord.html. Fills its parent (a Stack
/// over the page); only the bulb takes touches.
class PullCordLayer extends ConsumerStatefulWidget {
  const PullCordLayer({super.key});

  static const hintSeenKey = 'pull_cord_hint_seen';

  /// Box the cord hangs in, from the top-right corner of the screen.
  static const boxWidth = 88.0;
  static const boxHeight = 300.0;

  @override
  ConsumerState<PullCordLayer> createState() => _PullCordLayerState();
}

class _PullCordLayerState extends ConsumerState<PullCordLayer> with TickerProviderStateMixin {
  static const _frame = Duration(microseconds: 16667);
  static const _flashHold = Duration(milliseconds: 180);
  static const _flashFade = Duration(milliseconds: 500);

  final _rope = RopePhysics(anchor: const Offset(PullCordLayer.boxWidth / 2, 0));
  final _repaint = ValueNotifier<int>(0);
  final _random = math.Random();
  late final Ticker _ticker = createTicker(_onTick);
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: _flashHold + _flashFade,
  );
  Duration _last = Duration.zero;
  Duration _accumulated = Duration.zero;
  Timer? _introSway;
  Timer? _switchTimer;
  late bool _hintVisible =
      !(ref.read(sharedPreferencesProvider).getBool(PullCordLayer.hintSeenKey) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A small sway on arrival, like the prototype.
    if (_introSway == null && !Motion.reduced(context)) {
      _introSway = Timer(const Duration(milliseconds: 400), () {
        _rope.kick(9);
        _wake();
      });
    }
  }

  @override
  void dispose() {
    _introSway?.cancel();
    _switchTimer?.cancel();
    _ticker.dispose();
    _flash.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _last = Duration.zero;
    _accumulated = Duration.zero;
    _ticker.start();
  }

  /// Fixed 60 Hz physics step, so 90/120 Hz screens don't run it faster.
  void _onTick(Duration elapsed) {
    _accumulated += elapsed - _last;
    _last = elapsed;
    var steps = 0;
    while (_accumulated >= _frame && steps < 4) {
      _rope.step();
      _accumulated -= _frame;
      steps++;
    }
    if (steps == 4) _accumulated = Duration.zero;
    _repaint.value++;
    if (_rope.settled) _ticker.stop();
  }

  Brightness get _showing => effectiveBrightness(
        ref.read(themeModeProvider),
        MediaQuery.platformBrightnessOf(context),
      );

  void _toggle({required bool reduced}) {
    HapticFeedback.lightImpact();
    _hideHint();
    final showing = _showing;
    void flip() => ref.read(themeModeProvider.notifier).toggle(showing);
    if (reduced) {
      flip();
      return;
    }
    _flash.forward(from: 0);
    _switchTimer?.cancel();
    _switchTimer = Timer(const Duration(milliseconds: 120), flip);
  }

  void _hideHint() {
    if (!_hintVisible) return;
    setState(() => _hintVisible = false);
    ref.read(sharedPreferencesProvider).setBool(PullCordLayer.hintSeenKey, true);
  }

  void _onTap() {
    _rope.kick(_random.nextBool() ? 8 : -8);
    _wake();
  }

  void _onPanStart(DragStartDetails d) {
    _rope.startDrag(d.localPosition);
    _wake();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _rope.dragTo(d.localPosition);
    _wake();
  }

  void _onPanEnd() {
    final toggled = _rope.release(swingRight: _random.nextBool());
    if (toggled) {
      _toggle(reduced: false);
    } else if (_rope.maxPull > 4) {
      _hideHint();
    }
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    final dark = effectiveBrightness(
          ref.watch(themeModeProvider),
          MediaQuery.platformBrightnessOf(context),
        ) ==
        Brightness.dark;

    return Stack(
      children: [
        // Short warm flash when the light switches.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _flash,
              builder: (context, _) {
                final t = _flash.value;
                const hold = 180 / 680;
                final o = !_flash.isAnimating
                    ? 0.0
                    : t < hold
                        ? 1.0
                        : 1 - Curves.easeOut.transform((t - hold) / (1 - hold));
                if (o <= 0) return const SizedBox.expand();
                return Opacity(
                  opacity: o,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.64, -0.4),
                        radius: 1.7,
                        colors: [Color.fromRGBO(255, 225, 160, 0.55), Color.fromRGBO(255, 225, 160, 0)],
                        stops: [0, 0.55],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          width: PullCordLayer.boxWidth,
          height: PullCordLayer.boxHeight,
          child: Semantics(
            button: true,
            label: dark ? 'Switch to light mode' : 'Switch to dark mode',
            onTap: () => _toggle(reduced: reduced),
            excludeSemantics: true,
            child: GestureDetector(
              dragStartBehavior: DragStartBehavior.down,
              onTap: reduced ? () => _toggle(reduced: true) : _onTap,
              onPanStart: reduced ? null : _onPanStart,
              onPanUpdate: reduced ? null : _onPanUpdate,
              onPanEnd: reduced ? null : (_) => _onPanEnd(),
              onPanCancel: reduced ? null : _onPanEnd,
              child: CustomPaint(
                key: const ValueKey('pull-cord'),
                size: const Size(PullCordLayer.boxWidth, PullCordLayer.boxHeight),
                painter: PullCordPainter(
                  rope: _rope,
                  lit: !dark,
                  cordColor: c.textSecondary,
                  repaint: _repaint,
                ),
              ),
            ),
          ),
        ),
        // First visit only. Beside the bulb, clear of the stats card.
        Positioned(
          top: 192,
          right: 52,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _hintVisible ? 0.55 : 0,
              duration: const Duration(milliseconds: 400),
              child: ExcludeSemantics(
                child: Text(
                  reduced ? 'Tap the light' : 'Pull the light',
                  style: AppText.body(size: 11, color: c.text),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
