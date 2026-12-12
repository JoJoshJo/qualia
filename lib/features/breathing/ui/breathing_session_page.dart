import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/gold_blob.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/qualia_background.dart';
import '../../player/audio/audio_backend.dart';
import '../../player/state/mixer_controller.dart';
import '../../player/state/sleep_timer_controller.dart';
import '../../../core/format.dart';
import '../../journal/state/reflection_offer.dart';
import '../../journal/ui/reflection.dart';
import '../data/breathing_session.dart';
import '../data/breathing_timeline.dart';
import '../data/practice_log.dart';
import '../state/breathing_setup.dart';

/// Guided breathing: "Get ready" count-in, then the blob grows on the
/// in-breath, holds, and shrinks on the out-breath, exactly on the pattern's
/// timing. Ends with the finish view (Again / Done).
class BreathingSessionPage extends ConsumerStatefulWidget {
  const BreathingSessionPage({super.key});

  @override
  ConsumerState<BreathingSessionPage> createState() => _BreathingSessionPageState();
}

class _BreathingSessionPageState extends ConsumerState<BreathingSessionPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final BreathingSetup _setup = ref.read(breathingSetupProvider);
  late final DateTime Function() _now = ref.read(clockProvider);
  late final BreathingSession _session =
      BreathingSession(pattern: _setup.pattern, minutes: _setup.minutes, now: _now());
  late final Ticker _ticker = createTicker((_) => _onFrame());
  late final MixerController _mixer = ref.read(mixerProvider.notifier);
  late final AudioBackend _audio = ref.read(audioBackendProvider);
  late final PracticeLog _log = ref.read(practiceLogProvider);

  /// (stage, cycle, phase) last time we looked, to spot changes.
  Object? _lastKey;
  int _lastGetReady = -1;
  bool _saved = false;
  bool _startedSound = false;
  Duration _savedSeconds = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Resolve dependencies now; ref isn't safe to use in dispose().
    _mixer;
    _audio;
    _log;
    _keepScreenOn(true);
    // Providers can't change while the tree builds; start the sound after.
    Future.microtask(_startSound);
    _ticker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _keepScreenOn(false);
    final mixer = _mixer;
    if (_startedSound) {
      Future.microtask(() async {
        await mixer.pause();
        mixer.guided = false;
      });
    }
    super.dispose();
  }

  // Leaving the app pauses the session (and the timing with it).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (_session.stage(_now()) case SessionStage.getReady || SessionStage.breathing) _pause();
    }
  }

  void _keepScreenOn(bool on) {
    // No plugin in widget tests; a missed wakelock shouldn't stop a session.
    unawaited(WakelockPlus.toggle(enable: on).catchError((Object _) {}));
  }

  void _startSound() {
    final id = _setup.soundId;
    if (id == null || !mounted) return;
    _startedSound = true;
    _mixer.guided = true;
    _mixer.solo(id);
  }

  void _onFrame() {
    final now = _now();
    final stage = _session.stage(now);
    switch (stage) {
      case SessionStage.getReady:
        final n = _session.getReadyCount(now);
        if (n != _lastGetReady) {
          if (_lastGetReady == -1) _announce('Get ready');
          _lastGetReady = n;
        }
      case SessionStage.breathing:
        final f = _session.frame(now);
        final key = (f.cycle, f.phaseIndex);
        if (key != _lastKey) {
          _lastKey = key;
          _cue(f);
        }
      case SessionStage.paused:
        break;
      case SessionStage.finished:
        _finish();
    }
    setState(() {});
  }

  /// Phase change: light haptic, soft chime, screen reader announcement.
  void _cue(BreathFrame f) {
    if (_setup.haptics) HapticFeedback.lightImpact();
    if (_setup.chime) _audio.chime();
    _announce('${f.phase.label}, ${f.phase.seconds} seconds');
  }

  void _announce(String message) {
    final view = View.maybeOf(context);
    if (view == null) return;
    SemanticsService.sendAnnouncement(view, message, Directionality.of(context));
  }

  void _pause() {
    _session.pause(_now());
    _ticker.stop();
    if (_startedSound) _mixer.pause();
    _announce('Paused');
    setState(() {});
  }

  void _resume() {
    _session.resume(_now());
    if (_startedSound) _mixer.play();
    _ticker.start();
    setState(() {});
  }

  void _end() {
    _session.end(_now());
    _finish();
    setState(() {});
  }

  /// Runs once per session: save it, wind down sound and screen.
  void _finish() {
    if (_saved) return;
    _saved = true;
    _ticker.stop();
    final done = _session.elapsed(_now());
    _savedSeconds = done;
    final session = PracticeSession(
      type: PracticeSession.breathing,
      pattern: _setup.patternId,
      seconds: done.inSeconds,
      date: _now(),
    );
    _log.add(session);
    _finished = ReflectionRules.offers(session.type, session.seconds) ? session : null;
    if (_setup.haptics) HapticFeedback.mediumImpact();
    if (_setup.chime) _audio.chime();
    if (_startedSound) _mixer.pause();
    _keepScreenOn(false);
    _announce('Well done');
  }

  /// The finished session, when it's long enough to reflect on.
  PracticeSession? _finished;

  void _reflect() {
    final s = _finished!;
    openReflection(
      context,
      ref,
      FinishedSession(
        sessionId: s.id,
        label: '${_setup.pattern.name} · ${Format.duration(s.seconds)}',
        title: '',
      ),
    );
  }

  void _again() {
    _session.restart(_now());
    _saved = false;
    _lastKey = null;
    _lastGetReady = -1;
    _keepScreenOn(true);
    if (_startedSound) _mixer.play();
    _ticker.start();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = _now();
    final stage = _session.stage(now);
    return QualiaBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: Motion.medium,
            child: stage == SessionStage.finished
                ? _FinishView(
                    key: const ValueKey('finish'),
                    seconds: _savedSeconds.inSeconds,
                    patternName: _setup.pattern.name,
                    onAgain: _again,
                    onDone: () => context.go(Routes.meditate),
                    onReflect: _finished == null ? null : _reflect,
                  )
                : _BreathingView(
                    key: const ValueKey('session'),
                    session: _session,
                    now: now,
                    stage: stage,
                    onPause: _pause,
                    onResume: _resume,
                    onEnd: _end,
                  ),
          ),
        ),
      ),
    );
  }
}

class _BreathingView extends StatelessWidget {
  const _BreathingView({
    super.key,
    required this.session,
    required this.now,
    required this.stage,
    required this.onPause,
    required this.onResume,
    required this.onEnd,
  });

  final BreathingSession session;
  final DateTime now;
  final SessionStage stage;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    final f = session.frame(now);
    final ready = stage == SessionStage.getReady;
    final paused = stage == SessionStage.paused;
    final caution = session.pattern.caution;

    final caption = ready
        ? 'Get ready · ${session.getReadyCount(now)}'
        : paused
            ? 'Paused'
            : f.caption;

    final width = MediaQuery.sizeOf(context).width;
    final ring = math.min(width - 64, 320.0);
    final blob = ring * 0.62;
    // Small on empty lungs, full size on a full breath. Reduce motion: still.
    final scale = reduced ? 0.82 : 0.6 + 0.4 * (ready ? 0 : f.size);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          Row(
            children: [
              GlassIconButton(icon: Icons.close_rounded, tooltip: 'End session', onPressed: onEnd),
              Expanded(
                child: Text(
                  session.pattern.name,
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 15, weight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
          if (caution != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline_rounded, size: 15, color: c.accent),
                const SizedBox(width: 6),
                Text(caution, style: AppText.body(size: 13, color: c.accent)),
              ],
            ),
          ],
          Expanded(
            child: Center(
              child: SizedBox.square(
                dimension: ring,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Thin ring: time left in the session.
                    CustomPaint(
                      size: Size.square(ring),
                      painter: _RingPainter(
                        fraction: f.remainingFraction,
                        color: c.accent,
                        track: c.track,
                      ),
                    ),
                    // Reduce motion: an inner ring fills through each phase.
                    if (reduced && !ready)
                      CustomPaint(
                        size: Size.square(ring * 0.82),
                        painter: _RingPainter(
                          fraction: f.phaseProgress,
                          color: c.textSecondary,
                          track: c.track,
                          width: 4,
                        ),
                      ),
                    Transform.scale(
                      scale: scale,
                      child: HeroCover(
                        tag: HeroTags.breathe,
                        clip: false,
                        child: GoldBlob(size: blob, breathe: false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            liveRegion: true,
            label: ready ? 'Get ready' : (paused ? 'Paused' : f.phase.label),
            excludeSemantics: true,
            child: Text(caption, style: AppText.display(size: 30)),
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: Text(
              ready ? 'Find a comfortable position' : _left(f.remaining),
              style: AppText.sub(context, size: 13),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: 200,
            child: GoldButton(
              label: paused ? 'Resume' : 'Pause',
              icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              expand: true,
              onPressed: paused ? onResume : onPause,
            ),
          ),
        ],
      ),
    );
  }

  static String _left(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')} left';
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.color, required this.track, this.width = 2});

  final double fraction;
  final Color color;
  final Color track;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = track,
    );
    if (fraction <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}

class _FinishView extends StatelessWidget {
  const _FinishView({
    super.key,
    required this.seconds,
    required this.patternName,
    required this.onAgain,
    required this.onDone,
    this.onReflect,
  });

  final int seconds;
  final String patternName;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  /// "Write a reflection", offered (never forced) after a finished session.
  final VoidCallback? onReflect;

  /// "3 minutes", "1 minute", "45 seconds".
  static String amount(int seconds) {
    if (seconds < 60) return '$seconds second${seconds == 1 ? '' : 's'}';
    final m = (seconds / 60).round();
    return '$m minute${m == 1 ? '' : 's'}';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width * 0.4;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        children: [
          const Spacer(),
          GoldBlob(size: size),
          const SizedBox(height: 36),
          Text('Well done', style: AppText.display(size: 34)),
          const SizedBox(height: 8),
          Text(
            '${amount(seconds)} of $patternName',
            textAlign: TextAlign.center,
            style: AppText.body(size: 15, color: context.colors.textSecondary),
          ),
          if (onReflect != null) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: onReflect,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Write a reflection'),
            ),
          ],
          const Spacer(),
          GoldButton(label: 'Again', icon: Icons.replay_rounded, expand: true, onPressed: onAgain),
          const SizedBox(height: 10),
          TextButton(onPressed: onDone, child: const Text('Done')),
        ],
      ),
    );
  }
}
