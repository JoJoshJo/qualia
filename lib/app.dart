import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/settings/state/settings.dart';

class QualiaApp extends ConsumerWidget {
  const QualiaApp({super.key});

  static final _light = AppTheme.light();
  static final _dark = AppTheme.dark();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reduce motion (the phone's or Qualia's own): switch modes at once.
    final reduce = ref.watch(motionSettingProvider) == MotionSetting.reduced ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return MaterialApp.router(
      title: 'Qualia',
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      themeMode: ref.watch(themeModeProvider),
      // Colours lerp, so switching modes crossfades the whole app.
      themeAnimationDuration: reduce ? Duration.zero : AppTheme.switchDuration,
      themeAnimationCurve: Curves.easeInOut,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final icons = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness: icons,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarIconBrightness: icons,
          ),
          // One shared backdrop for small grouped frosts (pills on photos).
          child: BackdropGroup(child: MotionScope(child: child!)),
        );
      },
    );
  }
}
