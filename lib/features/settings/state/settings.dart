import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../admin/data/moderation_repository.dart';
import '../../audio/data/audio_repository.dart';
import '../../book_club/data/club_admin_repository.dart';
import '../../profile/ui/pull_cord/pull_cord.dart';

/// Reduce motion: follow the phone, or always on in Qualia.
enum MotionSetting { system, reduced }

class MotionSettingController extends Notifier<MotionSetting> {
  static const key = 'reduce_motion';

  @override
  MotionSetting build() =>
      ref.watch(sharedPreferencesProvider).getBool(key) == true ? MotionSetting.reduced : MotionSetting.system;

  Future<void> set(MotionSetting m) async {
    state = m;
    await ref.read(sharedPreferencesProvider).setBool(key, m == MotionSetting.reduced);
  }
}

final motionSettingProvider =
    NotifierProvider<MotionSettingController, MotionSetting>(MotionSettingController.new);

/// Turns on the phone's "remove animations" for the whole app when the
/// in-app setting is on; every animation already reads it (Motion.reduced).
class MotionScope extends ConsumerWidget {
  const MotionScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(motionSettingProvider) == MotionSetting.system) return child;
    return MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child);
  }
}

/// Phone settings kept when someone signs out or deletes their account:
/// they belong to the device, not the person.
/// The mock repositories stand in for the server, so they stay too.
const deviceKeys = {
  ThemeModeController.prefsKey,
  MotionSettingController.key,
  PullCordLayer.hintSeenKey,
  MockAudioRepository.key,
  MockClubAdminRepository.key,
  MockModerationRepository.key,
};
