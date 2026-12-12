import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/ui/admin_audio_pages.dart';
import '../../features/admin/ui/admin_club_pages.dart';
import '../../features/admin/ui/admin_hub_page.dart';
import '../../features/admin/ui/moderation_pages.dart';
import '../../features/audio/data/audio_post.dart';
import '../../features/auth/data/session.dart';
import '../../features/auth/ui/email_auth_screen.dart';
import '../../features/auth/ui/welcome_screen.dart';
import '../../features/book_club/data/book_club_models.dart';
import '../../features/book_club/ui/blocked_users_page.dart';
import '../../features/journal/ui/journal_entry_page.dart';
import '../../features/journal/ui/journal_page.dart';
import '../../features/progress/ui/progress_page.dart';
import '../../features/saved/saved_page.dart';
import '../../features/settings/ui/about_page.dart';
import '../../features/settings/ui/edit_profile_page.dart';
import '../../features/settings/ui/notifications_page.dart';
import '../../features/book_club/ui/book_club_screen.dart';
import '../../features/book_club/ui/recommend_page.dart';
import '../../features/book_club/ui/thread_page.dart';
import '../../features/breathing/ui/breathe_setup_page.dart';
import '../../features/breathing/ui/breathing_session_page.dart';
import '../../features/details/ui/audio_detail_page.dart';
import '../../features/details/ui/book_detail_page.dart';
import '../../features/details/ui/episode_detail_page.dart';
import '../../features/details/ui/meditate_pages.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/meditate/ui/meditate_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/plan/data/plan_reminders.dart';
import '../../features/plan/ui/my_plan_page.dart';
import '../../features/plan/ui/plan_quiz_page.dart';
import '../../features/podcast/data/episode.dart';
import '../../features/podcast/ui/podcast_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/player/ui/player_screen.dart';
import '../motion/fade_through_branches.dart';
import '../motion/hero_cover.dart';
import '../theme/app_theme.dart';
import '../motion/page_transitions.dart';
import '../widgets/app_shell.dart';
import 'auth_redirect.dart';
import 'routes.dart';

export 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// A detail route: fade-and-rise page over the tabs (root navigator).
GoRoute _detail(String path, Widget Function(GoRouterState s) build) => GoRoute(
      path: path,
      pageBuilder: (context, state) => fadeRisePage(state: state, child: build(state)),
    );

(bool, bool) _gate(Session s) => (s.signedIn, s.onboarded);

T? _extra<T>(GoRouterState s) => s.extra is T ? s.extra as T : null;

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects only when sign-in / onboarding changes (not on every
  // profile edit, which would rebuild the page stack).
  final refresh = ValueNotifier<(bool, bool)>(_gate(ref.read(sessionProvider)));
  ref.listen(sessionProvider.select(_gate), (_, next) => refresh.value = next);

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
      // The welcome screen is photo-based and stays dark in both modes.
      GoRoute(
        path: Routes.welcome,
        builder: (_, _) => AnnotatedRegion(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
          child: Theme(data: _welcomeTheme, child: const WelcomeScreen()),
        ),
      ),
      _detail(Routes.signUp, (_) => const EmailAuthScreen(mode: EmailAuthMode.signUp)),
      _detail(Routes.logIn, (_) => const EmailAuthScreen(mode: EmailAuthMode.logIn)),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),

      StatefulShellRoute(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        navigatorContainerBuilder: (context, shell, children) =>
            FadeThroughBranches(currentIndex: shell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.podcast, builder: (_, _) => const PodcastScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.meditate, builder: (_, _) => const MeditateScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.bookClub, builder: (_, _) => const BookClubScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      // Detail pages, pushed over the tab bar.
      _detail('/episode/:id', (s) => EpisodeDetailPage(
            id: s.pathParameters['id']!,
            initial: _extra<Episode>(s),
          )),
      _detail('/audio/:id', (s) => AudioDetailPage(
            id: s.pathParameters['id']!,
            initial: _extra<AudioPost>(s),
          )),
      _detail('/book/:id', (s) => BookDetailPage(
            id: s.pathParameters['id']!,
            initial: _extra<Book>(s),
          )),
      _detail('/thread/:id', (s) => ThreadPage(
            id: s.pathParameters['id']!,
            initial: _extra<ClubThread>(s),
          )),
      _detail('/sound/:id', (s) => SoundDetailPage(id: s.pathParameters['id']!)),
      _detail(Routes.breathe, (_) => const BreatheSetupPage()),
      _detail(Routes.breatheSession, (_) => const BreathingSessionPage()),
      _detail(Routes.sounds, (_) => const SoundsPage()),
      _detail(Routes.stanAudio, (_) => const StanAudioPage()),
      _detail(Routes.sleep, (_) => PlaceholderPage.sleep()),
      _detail(Routes.plan, (_) => const MyPlanPage()),
      _detail(Routes.planQuiz, (s) => PlanQuizPage(returnToPlan: s.extra == true)),
      _detail(Routes.recommend, (_) => const RecommendPage()),
      _detail(Routes.blockedUsers, (_) => const BlockedUsersPage()),
      _detail(Routes.journal, (_) => const JournalPage()),
      _detail(Routes.journalEntry, (s) => JournalEntryPage(
            args: s.extra is JournalEntryArgs ? s.extra! as JournalEntryArgs : const JournalEntryArgs(),
          )),
      _detail(Routes.progress, (_) => const ProgressPage()),
      _detail(Routes.editProfile, (_) => const EditProfilePage()),
      _detail(Routes.saved, (_) => const SavedPage()),
      _detail(Routes.notifications, (_) => const NotificationsPage()),
      _detail(Routes.admin, (_) => const AdminHubPage()),
      _detail(Routes.adminAudio, (_) => const AdminAudioPage()),
      _detail(Routes.adminAudioEdit, (s) => AdminAudioEditPage(id: s.extra as String?)),
      _detail(Routes.adminThreads, (_) => const AdminThreadsPage()),
      _detail(Routes.adminBook, (_) => const AdminBookPage()),
      _detail(Routes.adminVotes, (_) => const AdminVotesPage()),
      _detail(Routes.adminRecs, (_) => const AdminRecsPage()),
      _detail(Routes.adminReports, (_) => const ReportsPage()),
      _detail(Routes.adminMembers, (_) => const MembersPage()),
      _detail(Routes.adminLog, (_) => const ModLogPage()),
      _detail('/about/:doc', (s) => AboutPage(doc: AboutDoc.byName(s.pathParameters['doc']!) ?? AboutDoc.terms)),
      GoRoute(
        path: Routes.player,
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, s) => slideUpPage(
          state: s,
          child: PlayerScreen(heroTag: s.extra ?? HeroTags.player),
        ),
      ),
    ],
  );

  // Tapping a plan reminder opens My plan (also when it launched the app).
  final reminders = ref.read(planRemindersProvider);
  final opened = reminders.opened.listen((_) => router.push(Routes.plan));
  if (reminders.takeLaunchedFromReminder()) {
    WidgetsBinding.instance.addPostFrameCallback((_) => router.push(Routes.plan));
  }

  ref.onDispose(() {
    opened.cancel();
    router.dispose();
    refresh.dispose();
  });
  return router;
});

final _welcomeTheme = AppTheme.dark();
