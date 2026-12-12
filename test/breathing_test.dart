import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/features/journal/state/journal_controller.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/features/breathing/data/breathing_pattern.dart';
import 'package:qualia/features/breathing/data/breathing_session.dart';
import 'package:qualia/features/breathing/data/breathing_timeline.dart';
import 'package:qualia/features/breathing/data/practice_log.dart';
import 'package:qualia/features/breathing/state/breathing_setup.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;
import 'support/fake_audio_backend.dart';

const s = Duration(seconds: 1);
Duration secs(num n) => Duration(milliseconds: (n * 1000).round());

/// Steps through a whole session every 100 ms and records each phase change:
/// (start time, phase kind, how long it lasted).
List<(Duration, BreathPhaseKind, Duration)> walk(BreathingTimeline t) {
  final out = <(Duration, BreathPhaseKind, Duration)>[];
  Object? key;
  Duration? start;
  BreathPhaseKind? kind;
  for (var e = Duration.zero; e < t.total; e += const Duration(milliseconds: 100)) {
    final f = t.at(e);
    final k = (f.cycle, f.phaseIndex);
    if (k != key) {
      if (start != null) out.add((start, kind!, e - start));
      key = k;
      start = e;
      kind = f.phase.kind;
    }
  }
  out.add((start!, kind!, t.total - start));
  return out;
}

void main() {
  group('patterns', () {
    test('phase order and durations', () {
      List<(BreathPhaseKind, int)> shape(BreathingPattern p) =>
          [for (final ph in p.phases) (ph.kind, ph.seconds)];
      expect(shape(BreathingPattern.calm), [(BreathPhaseKind.inhale, 4), (BreathPhaseKind.exhale, 6)]);
      expect(shape(BreathingPattern.box), [
        (BreathPhaseKind.inhale, 4),
        (BreathPhaseKind.hold, 4),
        (BreathPhaseKind.exhale, 4),
        (BreathPhaseKind.holdEmpty, 4),
      ]);
      expect(shape(BreathingPattern.fourSevenEight), [
        (BreathPhaseKind.inhale, 4),
        (BreathPhaseKind.hold, 7),
        (BreathPhaseKind.exhale, 8),
      ]);
      expect(shape(BreathingPattern.quickReset), [
        (BreathPhaseKind.inhale, 2),
        (BreathPhaseKind.topUp, 1),
        (BreathPhaseKind.exhale, 6),
      ]);
      expect(BreathingPattern.fourSevenEight.caution, 'Stop if you feel dizzy.');
    });

    test('sessions are whole breaths closest to the chosen length', () {
      expect(BreathingPattern.calm.cyclesFor(1), 6); // 60 s
      expect(BreathingPattern.box.cyclesFor(3), 11); // 176 s
      expect(BreathingPattern.fourSevenEight.cyclesFor(1), 3); // 57 s
      expect(BreathingPattern.calm.cyclesFor(10), 60);
      // Quick reset is always 1 minute: 7 sighs of 9 s.
      expect(BreathingPattern.quickReset.cyclesFor(10), 7);
      expect(BreathingTimeline(BreathingPattern.quickReset, 7).total, const Duration(seconds: 63));
    });
  });

  group('timeline over a full session', () {
    for (final p in BreathingPattern.all) {
      for (final minutes in [1, 3]) {
        test('${p.name}, $minutes min: every phase in order, exact length', () {
          final t = BreathingTimeline(p, p.cyclesFor(minutes));
          final seen = walk(t);
          final expected = [
            for (final (start, phase) in t.schedule) (start, phase.kind, phase.duration),
          ];
          expect(seen, expected);
          expect(seen.length, t.cycles * p.phases.length);
          expect(seen.last.$1 + seen.last.$3, t.total);
          expect(t.at(t.total).done, isTrue);
        });
      }
    }

    test('countdown and blob size inside a phase', () {
      final t = BreathingTimeline(BreathingPattern.box, 2);
      expect(t.at(Duration.zero).caption, 'Breathe in · 4');
      expect(t.at(secs(0.5)).countdown, 4);
      expect(t.at(secs(3.2)).caption, 'Breathe in · 1');
      expect(t.at(secs(4)).caption, 'Hold · 4');
      expect(t.at(secs(8)).caption, 'Breathe out · 4');
      expect(t.at(secs(12)).caption, 'Hold · 4');
      expect(t.at(secs(16)).cycle, 1);

      expect(t.at(Duration.zero).size, 0);
      expect(t.at(secs(2)).size, closeTo(0.5, 1e-9)); // eased midpoint
      expect(t.at(secs(1)).size, lessThan(0.25)); // slow start (ease in-out)
      expect(t.at(secs(6)).size, 1); // hold full
      expect(t.at(secs(10)).size, closeTo(0.5, 1e-9));
      expect(t.at(secs(14)).size, 0); // hold empty
    });

    test('quick reset: big inhale, top-up to full, long exhale', () {
      final t = BreathingTimeline(BreathingPattern.quickReset, 1);
      expect(t.at(secs(1.999)).size, closeTo(0.75, 0.001));
      expect(t.at(secs(2)).phase.label, 'In again');
      expect(t.at(secs(2.999)).size, closeTo(1, 0.001));
      expect(t.at(secs(3)).phase.kind, BreathPhaseKind.exhale);
    });
  });

  group('session clock: count-in, pause, resume', () {
    final t0 = DateTime(2026, 12, 10, 8);

    test('3-second "Get ready", then breathing from zero', () {
      final b = BreathingSession(pattern: BreathingPattern.calm, minutes: 1, now: t0);
      expect(b.stage(t0), SessionStage.getReady);
      expect(b.getReadyCount(t0), 3);
      expect(b.getReadyCount(t0.add(secs(2.5))), 1);
      expect(b.elapsed(t0.add(secs(2.9))), Duration.zero);
      expect(b.stage(t0.add(secs(3))), SessionStage.breathing);
      expect(b.frame(t0.add(secs(3))).caption, 'Breathe in · 4');
    });

    test('pausing freezes the breath; resuming carries on from the same point', () {
      final b = BreathingSession(pattern: BreathingPattern.box, minutes: 1, now: t0);
      final pausedAt = t0.add(secs(3 + 5.5)); // 1.5 s into the hold
      b.pause(pausedAt);
      final frozen = b.frame(pausedAt);
      expect(frozen.caption, 'Hold · 3');

      final later = pausedAt.add(const Duration(minutes: 2));
      expect(b.stage(later), SessionStage.paused);
      expect(b.elapsed(later), secs(5.5));
      expect(b.frame(later).caption, frozen.caption);

      b.resume(later);
      expect(b.stage(later), SessionStage.breathing);
      expect(b.elapsed(later.add(s)), secs(6.5));

      // A second pause adds up correctly.
      b.pause(later.add(secs(2)));
      b.resume(later.add(secs(32)));
      expect(b.elapsed(later.add(secs(33))), secs(8.5));
    });

    test('pause during the count-in freezes it', () {
      final b = BreathingSession(pattern: BreathingPattern.calm, minutes: 1, now: t0);
      b.pause(t0.add(s));
      expect(b.getReadyCount(t0.add(secs(30))), 2);
      b.resume(t0.add(secs(30)));
      expect(b.stage(t0.add(secs(31))), SessionStage.getReady);
      expect(b.stage(t0.add(secs(32))), SessionStage.breathing);
    });

    test('finishes exactly at the end; never overshoots', () {
      final b = BreathingSession(pattern: BreathingPattern.calm, minutes: 1, now: t0);
      final end = t0.add(BreathingSession.getReady + b.total);
      expect(b.stage(end.subtract(const Duration(milliseconds: 1))), SessionStage.breathing);
      expect(b.stage(end), SessionStage.finished);
      expect(b.elapsed(end.add(const Duration(minutes: 5))), const Duration(seconds: 60));
      b.pause(end); // no-op once finished
      expect(b.isPaused, isFalse);
    });

    test('ending early keeps the time done; Again starts over', () {
      final b = BreathingSession(pattern: BreathingPattern.calm, minutes: 3, now: t0);
      b.end(t0.add(secs(3 + 42)));
      expect(b.stage(t0.add(const Duration(minutes: 9))), SessionStage.finished);
      expect(b.elapsed(t0.add(const Duration(minutes: 9))), secs(42));

      final again = t0.add(const Duration(minutes: 10));
      b.restart(again);
      expect(b.stage(again), SessionStage.getReady);
      expect(b.elapsed(again.add(secs(4))), s);
    });
  });

  group('saving sessions', () {
    test('saved on the phone with type, pattern, seconds and date', () async {
      SharedPreferences.setMockInitialValues({});
      final log = PracticeLog(await SharedPreferences.getInstance());
      final date = DateTime(2026, 12, 10, 7, 30);
      expect(
        await log.add(PracticeSession(type: 'breathing', pattern: 'box', seconds: 176, date: date)),
        isTrue,
      );
      expect(await log.add(PracticeSession(type: 'breathing', pattern: 'calm', seconds: 12, date: date)),
          isFalse,
          reason: 'too short to count');

      // A fresh store reading the same phone storage.
      final again = PracticeLog(await SharedPreferences.getInstance()).all();
      expect(again, hasLength(1));
      expect(again.single.type, 'breathing');
      expect(again.single.pattern, 'box');
      expect(again.single.seconds, 176);
      expect(again.single.date, date);
    });
  });

  group('session screen', () {
    late DateTime now;

    Future<FakeAudioBackend> startSession(WidgetTester t, {String pattern = 'calm', int minutes = 1}) async {
      now = DateTime(2026, 12, 10, 7);
      final audio = FakeAudioBackend();
      await pumpSignedInApp(t, audio: audio, overrides: [clockProvider.overrideWithValue(() => now)]);
      final c = ProviderScope.containerOf(t.element(find.byType(Navigator).first));
      c.read(breathingSetupProvider.notifier).update(
            BreathingSetup(patternId: pattern, minutes: minutes, soundId: 'rain'),
          );
      c.read(routerProvider).push('/breathe');
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      // Start is pinned: tappable without scrolling.
      await t.tap(find.text('Start · $minutes min'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      return audio;
    }

    /// Moves the fake clock and lets the screen draw a frame.
    Future<void> advance(WidgetTester t, Duration d) async {
      const step = Duration(milliseconds: 250);
      for (var done = Duration.zero; done < d; done += step) {
        now = now.add(step);
        await t.pump(step);
      }
    }

    testWidgets('get ready → breathe in/out with a cue per phase → well done, saved', (t) async {
      final audio = await startSession(t);
      expect(find.text('Get ready · 3'), findsOneWidget);
      expect(audio.loopsOn, isTrue, reason: 'background sound from the mixer');

      await advance(t, secs(3));
      expect(find.text('Breathe in · 4'), findsOneWidget);
      expect(audio.chimes, 1);

      await advance(t, secs(4));
      expect(find.text('Breathe out · 6'), findsOneWidget);
      expect(audio.chimes, 2);

      await advance(t, secs(56));
      expect(find.text('Well done'), findsOneWidget);
      expect(find.text('1 minute of Calm'), findsOneWidget);
      // 12 phase changes + 1 at the end.
      expect(audio.chimes, 13);
      expect(audio.loopsOn, isFalse, reason: 'background sound stops');

      final all = PracticeLog(await SharedPreferences.getInstance()).all();
      final saved = all.where((s) => s.type == 'breathing').toList();
      expect(saved.single.pattern, 'calm');
      // The background rain is saved as listening time too (plan progress).
      expect(all.where((s) => s.type == 'sound').single.pattern, 'rain');
      expect(saved.single.seconds, 60);

      // Offered, never forced: write a reflection linked to this session.
      await t.tap(find.text('Write a reflection'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('What did you notice?'), findsOneWidget);
      expect(find.text('After Calm · 1 min'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('journal-text')), 'Calmer');
      await t.pump(const Duration(seconds: 1));
      final c = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
      expect(c.read(journalProvider).single.sessionId, saved.single.id);
    });

    testWidgets('too short to save: no reflection offered', (t) async {
      await startSession(t, minutes: 3);
      await advance(t, secs(3 + 20));
      await t.tap(find.byTooltip('End session'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('20 seconds of Calm'), findsOneWidget);
      expect(find.text('Write a reflection'), findsNothing);
    });

    testWidgets('pause and resume keep the place in the breath', (t) async {
      await startSession(t, pattern: 'box');
      await advance(t, secs(3 + 5)); // 1 s into the hold
      expect(find.text('Hold · 3'), findsOneWidget);

      await t.tap(find.text('Pause'));
      await t.pump();
      expect(find.text('Paused'), findsOneWidget);
      await advance(t, const Duration(minutes: 1));
      expect(find.text('Paused'), findsOneWidget);

      await t.tap(find.text('Resume'));
      await t.pump();
      expect(find.text('Hold · 3'), findsOneWidget);
      await advance(t, secs(3));
      expect(find.text('Breathe out · 4'), findsOneWidget);
    });

    testWidgets('ending early shows what was done', (t) async {
      await startSession(t, minutes: 3);
      await advance(t, secs(3 + 40));
      await t.tap(find.byTooltip('End session'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('40 seconds of Calm'), findsOneWidget);
      expect(find.text('Write a reflection'), findsOneWidget);
      final breathing = PracticeLog(await SharedPreferences.getInstance()).all().where((s) => s.type == 'breathing');
      expect(breathing.single.seconds, 40);
    });
  });
}
