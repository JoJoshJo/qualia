import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../motion/motion.dart';

/// Builds item [index] (0 to itemCount - 1). The loop shows several copies
/// of each item; [hero] is true for exactly one copy, so shared-element
/// tags never clash. It moves to the copy that was last touched.
typedef DriftItemBuilder = Widget Function(BuildContext context, int index, bool hero);

/// A row that drifts slowly sideways in a seamless loop.
///
/// - Touch stops it at once; drag and fling freely; taps still open items.
/// - Drifting starts again [resumeAfter] the last touch, easing back in.
/// - Paused when off screen, under another page, in an inactive tab or
///   with the app in the background (no frames are drawn while paused).
/// - With reduce motion or a screen reader on: a plain scrollable row.
/// - Soft fades on both edges; it bleeds [bleed] px past its parent so
///   items glide in from the screen edge.
class DriftCarousel extends StatefulWidget {
  const DriftCarousel({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.itemExtent,
    required this.height,
    this.speed = 16,
    this.resumeAfter = const Duration(seconds: 5),
    this.easeIn = const Duration(milliseconds: 1600),
    this.bleed = 20,
    this.fade = 36,
  }) : assert(speed >= 12 && speed <= 20, 'Keep the drift slow: 12–20 px/s.');

  final int itemCount;
  final DriftItemBuilder itemBuilder;

  /// Width of one item including its gap. Same for every item, which keeps
  /// the endless loop cheap to lay out.
  final double itemExtent;
  final double height;

  /// Pixels per second at full speed.
  final double speed;
  final Duration resumeAfter;

  /// How long drifting takes to reach full speed after a pause.
  final Duration easeIn;
  final double bleed;
  final double fade;

  @override
  State<DriftCarousel> createState() => DriftCarouselState();
}

class DriftCarouselState extends State<DriftCarousel> with SingleTickerProviderStateMixin {
  // Start far enough into the loop that dragging back never hits the start.
  static const _cycles = 500;

  late final Ticker _ticker;
  late final AppLifecycleListener _life = AppLifecycleListener(onStateChange: _onLifecycle);
  ScrollController? _scroll;
  Duration _last = Duration.zero;
  double _ramp = 0;
  int _pointers = 0;
  bool _foreground = true;
  bool _static = true;
  Timer? _resume;
  Timer? _poll;

  /// Which copy of each item carries the Hero tag.
  final Map<int, int> _heroCopy = {};

  /// Drifting right now (frames are being drawn for it).
  @visibleForTesting
  bool get isDrifting => _ticker.isActive;

  /// Plain scrollable row (reduce motion or screen reader).
  @visibleForTesting
  bool get isStatic => _static;

  /// Waiting out the pause after a touch.
  @visibleForTesting
  bool get isWaitingAfterTouch => _pointers > 0 || _resume != null;

  @visibleForTesting
  double get offset => _scroll?.hasClients == true ? _scroll!.offset : 0;

  int get _origin => widget.itemCount * _cycles;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _life; // Start listening.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final static = Motion.reduced(context) || MediaQuery.accessibleNavigationOf(context);
    if (static == _static && (_static || _scroll != null)) return;
    _static = static;
    if (static) {
      _stop();
      _scroll?.dispose();
      _scroll = null;
    } else {
      _scroll = ScrollController(initialScrollOffset: _origin * widget.itemExtent - widget.bleed);
      _ramp = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
    }
  }

  @override
  void dispose() {
    _stop();
    _ticker.dispose();
    _life.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _onLifecycle(AppLifecycleState s) {
    _foreground = s == AppLifecycleState.resumed;
    _foreground ? _maybeStart() : _pause();
  }

  bool _onScreen() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return rect.overlaps(Offset.zero & MediaQuery.sizeOf(context));
  }

  bool _canDrift() {
    final scroll = _scroll;
    return mounted &&
        !_static &&
        _foreground &&
        !isWaitingAfterTouch &&
        scroll != null &&
        scroll.hasClients &&
        !scroll.position.isScrollingNotifier.value &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        _onScreen();
  }

  void _maybeStart() {
    if (!mounted || _static) return;
    if (_canDrift()) {
      _poll?.cancel();
      _poll = null;
      if (!_ticker.isActive) {
        _last = Duration.zero;
        _ramp = 0;
        _ticker.start();
      }
    } else {
      _pause();
    }
  }

  /// Stop drawing frames and check now and then whether to start again.
  void _pause() {
    if (_ticker.isActive) _ticker.stop();
    _ramp = 0;
    if (_static || isWaitingAfterTouch || !mounted) return;
    _poll ??= Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_canDrift()) _maybeStart();
    });
  }

  void _stop() {
    if (_ticker.isActive) _ticker.stop();
    _resume?.cancel();
    _resume = null;
    _poll?.cancel();
    _poll = null;
  }

  void _tick(Duration elapsed) {
    final dt = math.min((elapsed - _last).inMicroseconds / 1e6, 0.1);
    _last = elapsed;
    if (!_canDrift()) {
      _pause();
      return;
    }
    _ramp = math.min(1, _ramp + dt * 1e6 / widget.easeIn.inMicroseconds);
    final v = widget.speed * Curves.easeInOut.transform(_ramp);
    final scroll = _scroll!;
    scroll.jumpTo(scroll.offset + v * dt);
  }

  void _down(PointerDownEvent _) {
    _pointers++;
    _stop();
    _ramp = 0;
  }

  void _up(PointerEvent _) {
    _pointers = math.max(0, _pointers - 1);
    if (_pointers > 0 || _static) return;
    _resume?.cancel();
    _resume = Timer(widget.resumeAfter, () {
      _resume = null;
      _maybeStart();
    });
  }

  Widget _item(BuildContext context, int virtual) {
    final i = virtual % widget.itemCount;
    final hero = (_heroCopy[i] ?? _origin + i) == virtual;
    return Listener(
      onPointerDown: (_) {
        if (!hero) setState(() => _heroCopy[i] = virtual);
      },
      child: widget.itemBuilder(context, i, hero),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _static
        ? ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: widget.bleed),
            itemExtent: widget.itemExtent,
            itemCount: widget.itemCount,
            itemBuilder: (context, i) => widget.itemBuilder(context, i, true),
          )
        : ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemExtent: widget.itemExtent,
            itemBuilder: _item,
          );

    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth + widget.bleed * 2;
        final f = (widget.fade / width).clamp(0.0, 0.5);
        return SizedBox(
          height: widget.height,
          child: OverflowBox(
            minWidth: width,
            maxWidth: width,
            child: Listener(
              onPointerDown: _down,
              onPointerUp: _up,
              onPointerCancel: _up,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => LinearGradient(
                  colors: const [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
                  stops: [0, f, 1 - f, 1],
                ).createShader(r),
                child: list,
              ),
            ),
          ),
        );
      },
    );
  }
}
