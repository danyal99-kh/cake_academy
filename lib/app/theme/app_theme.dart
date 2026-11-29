import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppRadius {
  AppRadius._();
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 40;
  static const double xxl = 72;
}

const String kFontFamily = 'Vazirmatn';

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.pink,
    onPrimary: AppColors.charcoal,
    secondary: AppColors.butter,
    onSecondary: AppColors.charcoal,
    tertiary: AppColors.lavender,
    onTertiary: AppColors.charcoal,
    error: AppColors.error,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.charcoal,
  );

  TextStyle s(double size, FontWeight w, {Color? color, double h = 1.7}) =>
      TextStyle(
        fontSize: size,
        fontWeight: w,
        height: h,
        color: color ?? AppColors.charcoal,
      );

  final textTheme = TextTheme(
    displayLarge: s(52, FontWeight.w700, h: 1.35),
    displayMedium: s(40, FontWeight.w700, h: 1.4),
    headlineLarge: s(32, FontWeight.w700, h: 1.45),
    headlineMedium: s(26, FontWeight.w700, h: 1.5),
    headlineSmall: s(22, FontWeight.w700, h: 1.5),
    titleLarge: s(20, FontWeight.w700),
    titleMedium: s(17, FontWeight.w500),
    titleSmall: s(15, FontWeight.w500),
    bodyLarge: s(17, FontWeight.w400, h: 1.9),
    bodyMedium: s(15, FontWeight.w400, h: 1.8),
    bodySmall: s(13, FontWeight.w400, color: AppColors.muted),
    labelLarge: s(15, FontWeight.w500, h: 1.4),
  );

  final shape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
  const minSize = Size(48, 48); // touch-friendly

  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c, width: w),
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: kFontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: textTheme,
    dividerColor: AppColors.border,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.charcoal,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: shape,
        backgroundColor: AppColors.pink,
        foregroundColor: AppColors.charcoal,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: shape,
        foregroundColor: AppColors.charcoal,
        side: const BorderSide(color: AppColors.charcoal, width: 1.2),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: minSize,
        foregroundColor: AppColors.charcoal,
        textStyle: textTheme.labelLarge,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.charcoal, 1.5),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 1.5),
      labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.error),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.white,
      indicatorColor: AppColors.pink.withValues(alpha: 0.5),
      labelTextStyle: WidgetStatePropertyAll(textTheme.bodySmall?.copyWith(
        color: AppColors.charcoal,
        fontWeight: FontWeight.w500,
      )),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: AppColors.white,
      indicatorColor: AppColors.pink.withValues(alpha: 0.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.charcoal,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
  );
}
