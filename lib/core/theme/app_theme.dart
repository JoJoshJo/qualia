import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'qualia_colors.dart';

export 'qualia_colors.dart';

/// Text styles: Fraunces (light) for headings, Inter for body / UI.
/// With no [color], text takes the theme's text colour.
abstract final class AppText {
  static TextStyle display({double size = 27, Color? color}) => GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: FontWeight.w300,
        height: 1.12,
        letterSpacing: -0.01 * size,
        color: color,
      );

  static TextStyle body({double size = 14, FontWeight weight = FontWeight.w400, Color? color}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

  /// Secondary text (greetings, meta lines).
  static TextStyle sub(BuildContext context, {double size = 12}) => GoogleFonts.inter(
        fontSize: size,
        color: context.colors.textSecondary.withValues(alpha: 0.9),
      );
}

abstract final class AppTheme {
  static const radius = 24.0;

  /// How long a theme change crossfades.
  static const switchDuration = Duration(milliseconds: 600);

  static ThemeData dark() => _build(QualiaColors.dark);
  static ThemeData light() => _build(QualiaColors.light);

  static ThemeData _build(QualiaColors c) {
    final base = c.isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = GoogleFonts.interTextTheme(base.textTheme)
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
          labelLarge: AppText.body(weight: FontWeight.w600),
        )
        .apply(bodyColor: c.text, displayColor: c.text);

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [c],
      colorScheme: ColorScheme(
        brightness: c.brightness,
        primary: c.accent,
        onPrimary: c.onAccent,
        secondary: c.textSecondary,
        onSecondary: c.base,
        surface: c.surface,
        onSurface: c.text,
        onSurfaceVariant: c.textSecondary,
        outline: c.glassBorder,
        error: c.error,
        onError: c.base,
      ),
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      iconTheme: IconThemeData(color: c.textSecondary),
      dividerColor: c.glassBorder,
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.33),
        selectionHandleColor: c.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.glassFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        labelStyle: AppText.body(color: c.textSecondary),
        floatingLabelStyle: AppText.body(size: 13, color: c.accent),
        hintStyle: AppText.body(color: c.textSecondary.withValues(alpha: 0.5)),
        helperStyle: AppText.body(size: 12, color: c.textSecondary),
        prefixStyle: AppText.body(color: c.textSecondary),
        errorStyle: AppText.body(size: 12, color: c.error),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        border: border(c.glassBorder),
        enabledBorder: border(c.glassBorder),
        focusedBorder: border(c.accent),
        errorBorder: border(c.error.withValues(alpha: 0.7)),
        focusedErrorBorder: border(c.error),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: c.textSecondary, width: 1.4),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.onAccent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        titleTextStyle: AppText.display(size: 22, color: c.text),
        contentTextStyle: AppText.body(color: c.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        showDragHandle: true,
        dragHandleColor: c.textSubtle,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.isDark ? c.surface : c.text,
        contentTextStyle: AppText.body(color: c.isDark ? c.text : c.base),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: AppText.body(weight: FontWeight.w500),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.isDark ? c.surface : c.text,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppText.body(size: 12, color: c.isDark ? c.text : c.base),
      ),
    );
  }
}
