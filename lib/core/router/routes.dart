abstract final class Routes {
  // Signed out
  static const welcome = '/welcome';
  static const signUp = '/sign-up';
  static const logIn = '/log-in';

  // Signed in, not onboarded
  static const onboarding = '/onboarding';

  // Tabs
  static const home = '/';
  static const podcast = '/podcast';
  static const meditate = '/meditate';
  static const bookClub = '/book-club';
  static const profile = '/profile';

  static const tabs = [home, podcast, meditate, bookClub, profile];

  // Detail pages (pushed over the tabs)
  static String episode(String id) => '/episode/$id';
  static String audio(String id) => '/audio/$id';
  static String book(String id) => '/book/$id';
  static String thread(String id) => '/thread/$id';
  static String sound(String id) => '/sound/$id';
  static const breathe = '/breathe';
  static const breatheSession = '/breathe-session';
  static const sleep = '/sleep';
  static const sounds = '/sounds';
  static const stanAudio = '/stan';
  static const plan = '/plan';
  static const planQuiz = '/plan-quiz';
  static const recommend = '/recommend';
  static const blockedUsers = '/blocked-users';
  static const journal = '/journal';
  static const journalEntry = '/journal-entry';
  static const progress = '/progress';
  static const editProfile = '/edit-profile';
  static const saved = '/saved';
  static const notifications = '/notifications';
  static String about(String doc) => '/about/$doc';

  // Admin (moderators see reports, members and the log).
  static const admin = '/admin';
  static const adminAudio = '/admin/audio';
  static const adminAudioEdit = '/admin/audio/edit';
  static const adminThreads = '/admin/threads';
  static const adminBook = '/admin/book';
  static const adminVotes = '/admin/votes';
  static const adminRecs = '/admin/recommendations';
  static const adminReports = '/admin/reports';
  static const adminMembers = '/admin/members';
  static const adminLog = '/admin/log';
  static const player = '/player';

  static const authRoutes = {welcome, signUp, logIn};
}
