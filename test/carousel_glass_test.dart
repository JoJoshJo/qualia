import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/widgets/drift_carousel.dart';
import 'package:qualia/core/widgets/frost.dart';
import 'package:qualia/core/widgets/frost_header.dart';

/// A carousel of 6 items, 100 px each, with a tap counter.
class _Harness {
  _Harness([this.count = 6]);

  final int count;
  final taps = <int>[];
  final heroes = <int, Set<int>>{};

  Widget carousel() => DriftCarousel(
    itemCount: count,
    itemExtent: 100,
    height: 80,
    itemBuilder: (context, i, hero) => GestureDetector(
      onTap: () => taps.add(i),
      child: SizedBox(width: 90, height: 80, child: Text('item $i${hero ? ' hero' : ''}')),
    ),
  );
}

Future<DriftCarouselState> pumpCarousel(
  WidgetTester t,
  Widget carousel, {
  bool reduceMotion = false,
  bool screenReader = false,
  double above = 0,
}) async {
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion, accessibleNavigation: screenReader),
          child: Scaffold(
            body: ListView(
              children: [
                SizedBox(height: above),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: carousel),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
  return t.state<DriftCarouselState>(find.byType(DriftCarousel, skipOffstage: false));
}

/// Advances [d] in 16 ms frames.
Future<void> run(WidgetTester t, Duration d) async {
  final frames = d.inMilliseconds ~/ 16;
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  group('drift carousel', () {
    testWidgets('drifts slowly sideways, easing in to about 16 px/s', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      expect(s.isStatic, isFalse);
      expect(s.isDrifting, isTrue);
      final start = s.offset;
      await run(t, const Duration(milliseconds: 400));
      final early = s.offset - start;
      expect(early, greaterThan(0));
      expect(early, lessThan(16 * 0.4), reason: 'still easing in');

      await run(t, const Duration(seconds: 2));
      final a = s.offset;
      await run(t, const Duration(seconds: 2));
      expect((s.offset - a) / 2, closeTo(16, 1.5), reason: 'full speed, px per second');
    });

    testWidgets('touch stops it at once; resumes 5 s after the last touch, easing back in', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      await run(t, const Duration(seconds: 2));

      final g = await t.startGesture(t.getCenter(find.byType(DriftCarousel)));
      await t.pump();
      expect(s.isDrifting, isFalse);
      final held = s.offset;
      await run(t, const Duration(seconds: 3));
      expect(s.offset, held, reason: 'no drift while touching');
      await g.up();
      await t.pump();
      expect(s.isWaitingAfterTouch, isTrue);

      await run(t, const Duration(milliseconds: 4800));
      expect(s.isDrifting, isFalse);
      expect(s.offset, held);

      await run(t, const Duration(milliseconds: 400));
      expect(s.isDrifting, isTrue);
      final resumed = s.offset;
      await run(t, const Duration(milliseconds: 200));
      expect(s.offset - resumed, lessThan(16 * 0.2), reason: 'eases back in');
    });

    testWidgets('a second touch restarts the 5 s wait', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      await t.tap(find.byType(DriftCarousel), warnIfMissed: false);
      await run(t, const Duration(seconds: 3));
      await t.tap(find.byType(DriftCarousel), warnIfMissed: false);
      await run(t, const Duration(seconds: 3));
      expect(s.isDrifting, isFalse, reason: 'only 3 s since the last touch');
      await run(t, const Duration(milliseconds: 2200));
      expect(s.isDrifting, isTrue);
    });

    testWidgets('drag moves it freely; tap still opens the item', (t) async {
      final h = _Harness();
      final s = await pumpCarousel(t, h.carousel());
      final before = s.offset;
      await t.drag(find.byType(DriftCarousel), const Offset(-250, 0));
      await t.pump();
      expect(s.offset, greaterThan(before + 200));

      await t.tap(find.textContaining('item ').first);
      expect(h.taps, hasLength(1));
    });

    testWidgets('loops seamlessly in both directions', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      for (var i = 0; i < 5; i++) {
        await t.fling(find.byType(DriftCarousel), const Offset(600, 0), 3000);
        await t.pumpAndSettle();
      }
      expect(s.offset, greaterThan(0), reason: 'never reaches the start');
      expect(find.textContaining('item '), findsWidgets);
    });

    testWidgets('one Hero copy per item, moved to the copy you touch', (t) async {
      final h = _Harness();
      await pumpCarousel(t, h.carousel());
      for (var i = 0; i < 6; i++) {
        expect(find.text('item $i hero').evaluate().length, lessThanOrEqualTo(1));
      }
      // Touch a copy that isn't the hero yet: it becomes the hero.
      final plain = find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('item ') && !w.data!.endsWith('hero'),
      );
      final label = (t.widget<Text>(plain.first).data)!;
      await t.tap(plain.first);
      await t.pump();
      expect(find.text('$label hero'), findsOneWidget);
    });

    testWidgets('paused while off screen; starts once scrolled into view', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel(), above: 700);
      await run(t, const Duration(seconds: 1));
      expect(s.isDrifting, isFalse);
      final held = s.offset;

      await t.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await run(t, const Duration(seconds: 1));
      expect(s.isDrifting, isTrue);
      expect(s.offset, greaterThan(held));
    });

    testWidgets('paused in the background, resumes in the foreground', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      for (final st in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        t.binding.handleAppLifecycleStateChanged(st);
      }
      await t.pump();
      expect(s.isDrifting, isFalse);
      for (final st in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(st);
      }
      await run(t, const Duration(milliseconds: 100));
      expect(s.isDrifting, isTrue);
    });

    testWidgets('paused under another page', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel());
      final nav = t.state<NavigatorState>(find.byType(Navigator));
      nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('detail'))));
      await t.pumpAndSettle();
      expect(s.isDrifting, isFalse);
      nav.pop();
      await run(t, const Duration(seconds: 2));
      expect(s.isDrifting, isTrue);
    });

    testWidgets('reduce motion: a static, finite, scrollable row', (t) async {
      // 12 items: wider than the 800 px test screen.
      final h = _Harness(12);
      final s = await pumpCarousel(t, h.carousel(), reduceMotion: true);
      expect(s.isStatic, isTrue);
      await run(t, const Duration(seconds: 2));
      expect(s.isDrifting, isFalse);
      expect(find.text('item 0 hero'), findsOneWidget, reason: 'one copy of each, all heroes');
      // Still scrollable by hand.
      await t.drag(find.byType(DriftCarousel), const Offset(-300, 0));
      await t.pump();
      expect(find.text('item 0 hero'), findsNothing);
      // No endless loop: it stops at the last item.
      await t.fling(find.byType(DriftCarousel), const Offset(-3000, 0), 5000);
      await t.pumpAndSettle();
      expect(find.text('item 11 hero'), findsOneWidget);
    });

    testWidgets('screen reader on: the same plain list, nothing moves', (t) async {
      final s = await pumpCarousel(t, _Harness().carousel(), screenReader: true);
      expect(s.isStatic, isTrue);
      await run(t, const Duration(seconds: 1));
      expect(s.isDrifting, isFalse);
    });

    testWidgets('turning reduce motion on stops it straight away', (t) async {
      final h = _Harness();
      var reduce = false;
      late StateSetter set;
      await t.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, s) {
              set = s;
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
                child: Scaffold(body: Center(child: h.carousel())),
              );
            },
          ),
        ),
      );
      await t.pump();
      DriftCarouselState s() => t.state<DriftCarouselState>(find.byType(DriftCarousel));
      expect(s().isDrifting, isTrue);
      set(() => reduce = true);
      await t.pump();
      expect(s().isStatic, isTrue);
      expect(s().isDrifting, isFalse);
    });
  });

  group('glass', () {
    Widget frosted({bool reduceMotion = false, bool highContrast = false}) => MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion, highContrast: highContrast),
          child: const Scaffold(body: Frost(child: SizedBox(width: 100, height: 40))),
        ),
      ),
    );

    testWidgets('real blur normally; solid fallback with reduce motion or high contrast', (t) async {
      await t.pumpWidget(frosted());
      expect(find.byType(BackdropFilter), findsOneWidget);
      final blur = t.widget<BackdropFilter>(find.byType(BackdropFilter)).filter;
      expect(blur, ImageFilter.blur(sigmaX: Glass.sigma, sigmaY: Glass.sigma));
      expect(Glass.sigma, inInclusiveRange(12, 18));

      await t.pumpWidget(frosted(reduceMotion: true));
      expect(find.byType(BackdropFilter), findsNothing);
      await t.pumpWidget(frosted(highContrast: true));
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('frosted header appears only once the page scrolls', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FrostHeaderScope(
              title: 'Meditate',
              child: ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('row $i'))]),
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('frost-header')), findsNothing);
      await t.drag(find.byType(ListView), const Offset(0, -20));
      await t.pump();
      expect(find.byKey(const ValueKey('frost-header')), findsOneWidget);
      expect(
        t
            .widget<Opacity>(
              find.ancestor(of: find.byKey(const ValueKey('frost-header')), matching: find.byType(Opacity)).first,
            )
            .opacity,
        lessThan(1),
        reason: 'fades in',
      );
      await t.drag(find.byType(ListView), const Offset(0, -200));
      await t.pump();
      expect(find.text('Meditate'), findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, 400));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('frost-header')), findsNothing, reason: 'back at the top');
    });
  });
}
