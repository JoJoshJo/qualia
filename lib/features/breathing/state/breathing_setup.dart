import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import '../data/breathing_pattern.dart';

/// Choices on the setup screen; the last ones are remembered.
class BreathingSetup {
  const BreathingSetup({
    this.patternId = 'calm',
    this.minutes = 3,
    this.soundId,
    this.haptics = true,
    this.chime = true,
  });

  final String patternId;
  final int minutes;

  /// Background sound from the mixer, or none.
  final String? soundId;
  final bool haptics;
  final bool chime;

  BreathingPattern get pattern => BreathingPattern.byId(patternId);

  BreathingSetup copyWith({
    String? patternId,
    int? minutes,
    String? Function()? soundId,
    bool? haptics,
    bool? chime,
  }) =>
      BreathingSetup(
        patternId: patternId ?? this.patternId,
        minutes: minutes ?? this.minutes,
        soundId: soundId == null ? this.soundId : soundId(),
        haptics: haptics ?? this.haptics,
        chime: chime ?? this.chime,
      );
}

class BreathingSetupController extends Notifier<BreathingSetup> {
  static const _k = 'breathing_setup.';

  SharedPreferences get _p => ref.read(sharedPreferencesProvider);

  @override
  BreathingSetup build() {
    final p = ref.watch(sharedPreferencesProvider);
    final minutes = p.getInt('${_k}minutes');
    return BreathingSetup(
      patternId: p.getString('${_k}pattern') ?? 'calm',
      minutes: breathingLengths.contains(minutes) ? minutes! : 3,
      soundId: p.getString('${_k}sound'),
      haptics: p.getBool('${_k}haptics') ?? true,
      chime: p.getBool('${_k}chime') ?? true,
    );
  }

  void update(BreathingSetup s) {
    state = s;
    _p
      ..setString('${_k}pattern', s.patternId)
      ..setInt('${_k}minutes', s.minutes)
      ..setBool('${_k}haptics', s.haptics)
      ..setBool('${_k}chime', s.chime);
    final sound = s.soundId;
    sound == null ? _p.remove('${_k}sound') : _p.setString('${_k}sound', sound);
  }
}

final breathingSetupProvider =
    NotifierProvider<BreathingSetupController, BreathingSetup>(BreathingSetupController.new);
