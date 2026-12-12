/// Mirrors `user_role` in .brain/SCHEMA.md (QUALIA_MASTER §4).
/// moderator = user + handle reports, remove posts, suspend.
/// admin = moderator + audio, threads, votes, the book, roles.
enum UserRole {
  user('Member'),
  moderator('Moderator'),
  admin('Admin');

  const UserRole(this.label);
  final String label;

  bool atLeast(UserRole r) => index >= r.index;

  static UserRole byName(String? name) => values.where((r) => r.name == name).firstOrNull ?? user;
}

/// Thrown when someone without the role tries an admin action, even when
/// it's called directly rather than from the admin screens.
class AdminDenied implements Exception {
  const AdminDenied(this.needed);

  final UserRole needed;

  @override
  String toString() => 'AdminDenied: needs ${needed.name}';
}
