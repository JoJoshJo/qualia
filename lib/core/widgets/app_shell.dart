import 'package:flutter/material.dart';

import '../../features/journal/ui/reflection.dart';
import 'package:go_router/go_router.dart';

import '../../features/player/ui/mini_player.dart';
import 'glass_bottom_nav.dart';
import 'qualia_background.dart';

/// Tab shell: themed background behind every tab + floating glass nav.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    GlassNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    GlassNavItem(
      icon: Icons.podcasts_outlined,
      activeIcon: Icons.podcasts,
      label: 'Podcast',
    ),
    GlassNavItem(
      icon: Icons.self_improvement_outlined,
      activeIcon: Icons.self_improvement,
      label: 'Meditate',
    ),
    GlassNavItem(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book,
      label: 'Book club',
    ),
    GlassNavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ReflectionListener(
      child: QualiaBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // Content scrolls behind the floating glass bar.
          extendBody: true,
          body: navigationShell,
          // The mini player rides above the bar; Scaffold adds both heights
          // to the body's bottom padding, so tab content scrolls clear of it.
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MiniPlayer(),
              GlassBottomNav(
                items: _items,
                currentIndex: navigationShell.currentIndex,
                onTap: (i) => navigationShell.goBranch(
                  i,
                  // Tapping the active tab returns to its root.
                  initialLocation: i == navigationShell.currentIndex,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
