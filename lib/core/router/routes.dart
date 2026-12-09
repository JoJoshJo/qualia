abstract final class Routes {
  // Signed out
  static const welcome = '/welcome';
  static const signUp = '/sign-up';
  static const logIn = '/log-in';

  // Signed in, not onboarded
  static const onboarding = '/onboarding';

  // Tabs
  static const home = '/';
  static const explore = '/explore';
  static const community = '/community';
  static const profile = '/profile';

  static const authRoutes = {welcome, signUp, logIn};
}
