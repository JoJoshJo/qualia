import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../core/storage/prefs.dart';
import '../../auth/data/session.dart';
import '../../book_club/state/club_local.dart';
import '../../breathing/data/practice_log.dart';
import '../../breathing/state/breathing_setup.dart';
import '../../journal/state/journal_controller.dart';
import '../../plan/data/plan_reminders.dart';
import '../../plan/state/plan_controller.dart';
import '../../player/state/mixer_controller.dart';
import '../../player/state/player_controller.dart';
import '../../saved/saved_controller.dart';
import 'settings.dart';

/// Sign out and delete account. Everything is kept on this phone for now,
/// so both remove the person's data from it (journal, plan, progress,
/// saved, book club posts, reports, profile) so the next person to sign
/// in sees none of it. Only phone settings stay ([deviceKeys]).
class AccountActions {
  AccountActions(this._ref);

  final Ref _ref;

  Future<void> _wipe() async {
    // Stop audio first: stopping saves listening time, which is then wiped.
    await _ref.read(playerProvider.notifier).close();
    await _ref.read(mixerProvider.notifier).clear();
    await _ref.read(planRemindersProvider).schedule(const []);
    final prefs = _ref.read(sharedPreferencesProvider);
    for (final k in prefs.getKeys().toList()) {
      if (!deviceKeys.contains(k)) await prefs.remove(k);
    }
    for (final ProviderOrFamily p in [
      journalProvider,
      planProvider,
      clubLocalProvider,
      savedProvider,
      practiceLogProvider,
      resumeStoreProvider,
      breathingSetupProvider,
    ]) {
      _ref.invalidate(p);
    }
  }

  Future<void> signOut() async {
    await _wipe();
    await _ref.read(sessionProvider.notifier).signOut();
  }

  /// With the backend this also deletes the account on the server
  /// (Apple guideline 5.1.1(v)). For now there's only the phone.
  Future<void> deleteAccount() => signOut();
}

final accountActionsProvider = Provider((ref) => AccountActions(ref));
