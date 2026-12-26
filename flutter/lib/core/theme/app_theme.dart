import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static final ThemeData light = _build(AppColors.light, Brightness.light);
  static final ThemeData dark = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.green,
      onPrimary: c.onGreen,
      primaryContainer: c.mint,
      onPrimaryContainer: c.okText,
      secondary: c.green,
      onSecondary: c.onGreen,
      surface: c.tile,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      surfaceContainerHighest: c.track,
      outline: c.field,
      outlineVariant: c.line,
      error: c.red,
      onError: c.onGreen,
    );

    const stadium = StadiumBorder();
    const buttonSize = Size(64, 54);
    final fieldRadius = BorderRadius.circular(AppSpacing.field);

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: color, width: 2),
        );

    final text = TextTheme(
      headlineMedium: AppTextStyles.hi,
      headlineSmall: AppTextStyles.headline,
      titleLarge: AppTextStyles.bar,
      titleMedium: AppTextStyles.title,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.k,
      labelLarge: AppTextStyles.label,
    ).apply(bodyColor: c.ink, displayColor: c.ink);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [c],
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      fontFamily: 'Inter',
      textTheme: text,
      iconTheme: IconThemeData(color: c.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTextStyles.bar.copyWith(color: c.ink),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.green,
          foregroundColor: c.onGreen,
          disabledBackgroundColor: c.track,
          disabledForegroundColor: c.muted,
          elevation: 0,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: stadium,
          textStyle: AppTextStyles.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.tile,
          foregroundColor: c.ink,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: c.field, width: 2),
          shape: stadium,
          textStyle: AppTextStyles.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.link,
          minimumSize: const Size(48, 44),
          textStyle: AppTextStyles.label.copyWith(fontSize: 14, fontWeight: FontWeight.w900),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.green,
          foregroundColor: c.onGreen,
          shape: stadium,
          textStyle: AppTextStyles.label,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.tile,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: AppTextStyles.body.copyWith(color: c.muted),
        floatingLabelStyle: AppTextStyles.body.copyWith(color: c.link),
        hintStyle: AppTextStyles.body.copyWith(color: c.muted),
        helperStyle: AppTextStyles.small.copyWith(color: c.muted),
        errorStyle: AppTextStyles.small.copyWith(color: c.red, fontWeight: FontWeight.w700),
        prefixIconColor: c.muted,
        suffixIconColor: c.muted,
        border: border(c.field),
        enabledBorder: border(c.field),
        focusedBorder: border(c.green),
        errorBorder: border(c.red),
        focusedErrorBorder: border(c.red),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.green : c.field),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.green, linearTrackColor: c.track),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: AppTextStyles.label.copyWith(color: c.bg, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.tile,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.tile)),
        titleTextStyle: AppTextStyles.figure.copyWith(color: c.ink),
        contentTextStyle: AppTextStyles.body.copyWith(color: c.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.field,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.tile,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.green,
        headerForegroundColor: c.onGreen,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.small.copyWith(color: c.bg),
      ),
    );
  }
}
