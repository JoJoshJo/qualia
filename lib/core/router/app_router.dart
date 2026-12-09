import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/session.dart';
import '../../features/auth/ui/email_auth_screen.dart';
import '../../features/auth/ui/welcome_screen.dart';
import '../../features/community/ui/community_screen.dart';
import '../../features/explore/ui/explore_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../widgets/app_shell.dart';
import 'auth_redirect.dart';
import 'routes.dart';

export 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever sign-in / onboarding state changes.
  final refresh = ValueNotifier<Session>(ref.read(sessionProvider));
  ref.listen(sessionProvider, (_, next) => refresh.value = next);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      return authRedirect(
        location: state.matchedLocation,
        signedIn: session.signedIn,
        onboarded: session.onboarded,
      );
    },
    routes: [
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: Routes.signUp,
        builder: (_, _) => const EmailAuthScreen(mode: EmailAuthMode.signUp),
      ),
      GoRoute(
        path: Routes.logIn,
        builder: (_, _) => const EmailAuthScreen(mode: EmailAuthMode.logIn),
      ),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.explore, builder: (_, _) => const ExploreScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.community, builder: (_, _) => const CommunityScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
