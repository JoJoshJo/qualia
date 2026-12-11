import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/prefs.dart';
import 'features/player/audio/audio_backend.dart';
import 'features/player/audio/qualia_audio_handler.dart';
import 'features/plan/data/plan_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts are bundled in assets/fonts; never fetch them over the network.
  GoogleFonts.config.allowRuntimeFetching = false;
  _registerFontLicenses();

  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Load saved sign-in / onboarding state before the first frame so the
  // router can send the user straight to the right screen.
  final prefs = await SharedPreferences.getInstance();

  // One shared player (voice + ambient loops) with lock-screen controls.
  final audio = await QualiaAudioHandler.start();

  // Plan reminders (local notifications). Permission is asked only when
  // the user turns reminders on.
  final reminders = await LocalPlanReminders.start();

  runApp(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      audioBackendProvider.overrideWithValue(audio),
      planRemindersProvider.overrideWithValue(reminders),
    ],
    child: const QualiaApp(),
  ));
}

/// Show the bundled fonts' OFL licenses on Flutter's licenses page.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final family in const ['Fraunces', 'Inter']) {
      final text = await rootBundle.loadString('assets/fonts/$family-OFL.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
