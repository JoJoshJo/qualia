import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/prefs.dart';

/// Light / dark / follow-the-phone, saved on the device. Default: System.
class ThemeModeController extends Notifier<ThemeMode> {
  static const prefsKey = 'theme_mode';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ThemeMode build() => switch (_prefs.getString(prefsKey)) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await _prefs.setString(prefsKey, mode.name);
  }

  /// Flip whatever is showing now; this always picks an explicit mode
  /// (it leaves System). Used by the pull cord.
  Future<void> toggle(Brightness showing) =>
      set(showing == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

/// The brightness actually on screen for [mode] given the phone's setting.
Brightness effectiveBrightness(ThemeMode mode, Brightness platform) => switch (mode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => platform,
    };
