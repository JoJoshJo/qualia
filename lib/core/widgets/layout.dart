import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../motion/stagger.dart';
import '../theme/app_theme.dart';
import 'glass_bottom_nav.dart';
import 'glass_card.dart';
import 'frost_header.dart';
import 'glass_icon_button.dart';
import 'qualia_background.dart';

/// Scrolling page for a tab: room for the status bar on top (a frosted
/// header fades in there on scroll), room for the floating nav at the
/// bottom, and a staggered entrance for each child.
class TabScrollView extends StatelessWidget {
  const TabScrollView({super.key, required this.children, this.gap = 22, this.title});

  final List<Widget> children;
  final double gap;

  /// Shown in the frosted header once the page scrolls.
  final String? title;

  @override
  Widget build(BuildContext context) {
    return FrostHeaderScope(
      title: title,
      child: StaggerScope(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 16,
            20,
            GlassBottomNav.barHeight + GlassBottomNav.margin * 2 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            for (final (i, child) in children.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: i == children.length - 1 ? 0 : gap),
                child: StaggerItem(index: i, child: child),
              ),
          ],
        ),
      ),
    );
  }
}

/// Detail page: optional header (usually a Hero cover), a back button, and
/// staggered content.
class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.children,
    this.header,
    this.fullBleedHeader = false,
    this.headerHeight = 360,
    this.bottomBar,
    this.bottomBarHeight = _barHeight,
    this.onRefresh,
    this.title,
  });

  /// Shown in the frosted header once the page scrolls.
  final String? title;

  /// Room the pinned [bottomBar] needs (a 52 px button by default).
  final double bottomBarHeight;

  /// Pull to refresh, when given.
  final Future<void> Function()? onRefresh;

  /// Pinned above the safe area at the bottom (e.g. a Start button); the
  /// content scrolls behind it under a soft fade.
  final Widget? bottomBar;

  /// Fade above the bar, and the space a pinned bar (a 52 px button) needs.
  static const _fade = 48.0;
  static const _barHeight = 52.0;
  static const _barBottomGap = 16.0;

  /// Shown full-width at the top ([fullBleedHeader]) or centred.
  final Widget? header;
  final bool fullBleedHeader;
  final double headerHeight;
  final List<Widget> children;

  Widget _refreshable(Widget list) {
    final refresh = onRefresh;
    if (refresh == null) return list;
    return Builder(
      builder: (context) => RefreshIndicator(
        onRefresh: refresh,
        color: context.colors.accent,
        backgroundColor: context.colors.surface,
        edgeOffset: MediaQuery.paddingOf(context).top,
        child: list,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final bar = bottomBar;
    final content = [
      for (final (i, child) in children.indexed)
        Padding(
          padding: EdgeInsets.only(bottom: i == children.length - 1 ? 0 : 18),
          child: StaggerItem(index: i, child: child),
        ),
    ];

    return QualiaBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            FrostHeaderScope(
              title: title,
              barHeight: 60,
              // Over a full-bleed photo, only once the photo is mostly gone.
              startAt: header != null && fullBleedHeader ? headerHeight - 110 : 4,
              child: StaggerScope(
                child: _refreshable(
                  ListView(
                    physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: bar == null ? 40 + bottom : _fade + bottomBarHeight + _barBottomGap + bottom + 16,
                    ),
                    children: [
                      if (header != null && fullBleedHeader)
                        SizedBox(
                          height: headerHeight + top,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              header!,
                              // Fade into the page (outside the Hero, so it doesn't fly).
                              // Top stays dark over the photo (back button contrast),
                              // the bottom fades into the page colour of either mode.
                              IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        const Color(0x661B2A41),
                                        const Color(0x001B2A41),
                                        context.colors.base.withValues(alpha: 0),
                                        context.colors.base.withValues(alpha: 0.96),
                                      ],
                                      stops: [0, 0.25, 0.55, 1],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (header != null)
                        Padding(
                          padding: EdgeInsets.only(top: top + 68, bottom: 8),
                          child: Center(child: header),
                        )
                      else
                        SizedBox(height: top + 68),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: content),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (bar != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Stack(
                  children: [
                    // Soft fade into the bottom of the page gradient; taps
                    // pass through it to the content behind.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                context.colors.background.colors.last.withValues(alpha: 0),
                                context.colors.background.colors.last.withValues(alpha: 0.92),
                                context.colors.background.colors.last,
                              ],
                              stops: const [0, 0.45, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(padding: EdgeInsets.fromLTRB(22, _fade, 22, _barBottomGap + bottom), child: bar),
                  ],
                ),
              ),
            Positioned(
              left: 16,
              top: top + 8,
              child: GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: () => context.pop()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small muted heading above a section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(text, style: AppText.sub(context, size: 13))),
          ?trailing,
        ],
      ),
    );
  }
}

/// Renders an [AsyncValue]: a glass placeholder of [height] while loading.
class AsyncSlot<T> extends StatelessWidget {
  const AsyncSlot({super.key, required this.value, required this.builder, this.height = 96});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final double height;

  @override
  Widget build(BuildContext context) {
    return switch (value) {
      AsyncData(:final value) => builder(value),
      AsyncError(:final error) => GlassCard(child: Text('Couldn\'t load this: $error', style: AppText.sub(context))),
      _ => GlassCard(
        padding: EdgeInsets.zero,
        child: SizedBox(height: height),
      ),
    };
  }
}

/// Note that a feature is still on its way (shown on placeholder pages).
class ComingSoonNote extends StatelessWidget {
  const ComingSoonNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: context.colors.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppText.sub(context, size: 13))),
        ],
      ),
    );
  }
}
