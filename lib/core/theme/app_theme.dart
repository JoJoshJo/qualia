import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles: Fraunces (light) for headings, Inter for body / UI.
abstract final class AppText {
  static TextStyle display({double size = 27, Color color = AppColors.text}) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: FontWeight.w300,
        height: 1.12,
        letterSpacing: -0.01 * size,
        color: color,
      );

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.text,
  }) =>
      GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

  static TextStyle sub({double size = 12}) =>
      GoogleFonts.inter(fontSize: size, color: AppColors.mist.withValues(alpha: 0.85));
}

abstract final class AppTheme {
  static const radius = 24.0;

  static ThemeData dark() {
    final inter = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final textTheme = inter
        .copyWith(
          displayLarge: AppText.display(size: 40),
          displayMedium: AppText.display(size: 34),
          displaySmall: AppText.display(size: 30),
          headlineLarge: AppText.display(size: 27),
          headlineMedium: AppText.display(size: 24),
          headlineSmall: AppText.display(size: 20),
          titleLarge: AppText.body(size: 18, weight: FontWeight.w600),
          titleMedium: AppText.body(size: 15, weight: FontWeight.w500),
          titleSmall: AppText.body(size: 13, weight: FontWeight.w500),
          bodySmall: AppText.sub(),
          labelLarge: AppText.body(weight: FontWeight.w600),
        )
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: AppColors.base,
        secondary: AppColors.ring,
        onSecondary: AppColors.text,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.mist,
        outline: AppColors.glassBorder,
        error: AppColors.error,
        onError: AppColors.base,
      ),
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
        titleTextStyle: AppText.display(size: 22),
      ),
      iconTheme: const IconThemeData(color: AppColors.mist),
      dividerColor: AppColors.glassBorder,
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: Color(0x55D9B26F),
        selectionHandleColor: AppColors.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x14FFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        labelStyle: AppText.body(color: AppColors.mist),
        floatingLabelStyle: AppText.body(size: 13, color: AppColors.accent),
        hintStyle: AppText.body(color: AppColors.mist.withValues(alpha: 0.5)),
        prefixStyle: AppText.body(color: AppColors.mist),
        errorStyle: AppText.body(size: 12, color: AppColors.error),
        prefixIconColor: AppColors.mist,
        suffixIconColor: AppColors.mist,
        border: _inputBorder(AppColors.glassBorder),
        enabledBorder: _inputBorder(AppColors.glassBorder),
        focusedBorder: _inputBorder(AppColors.accent),
        errorBorder: _inputBorder(AppColors.error.withValues(alpha: 0.7)),
        focusedErrorBorder: _inputBorder(AppColors.error),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: AppColors.mist, width: 1.4),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.base),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        titleTextStyle: AppText.display(size: 22),
        contentTextStyle: AppText.body(color: AppColors.mist),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        showDragHandle: true,
        dragHandleColor: AppColors.ring,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        contentTextStyle: AppText.body(),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: AppText.body(weight: FontWeight.w500),
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color),
      );
}
