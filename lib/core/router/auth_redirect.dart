import 'routes.dart';

/// Where to send the user for [location], or null to stay.
///
/// - signed out → /welcome (sign up / log in screens allowed)
/// - signed in, not onboarded → /onboarding
/// - onboarded → never back to the auth or onboarding screens
String? authRedirect({
  required String location,
  required bool signedIn,
  required bool onboarded,
}) {
  final onAuth = Routes.authRoutes.contains(location);
  final onOnboarding = location == Routes.onboarding;

  if (!signedIn) return onAuth ? null : Routes.welcome;
  if (!onboarded) return onOnboarding ? null : Routes.onboarding;
  if (onAuth || onOnboarding) return Routes.home;
  return null;
}
