import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import 'apex_theme_colors.dart';

abstract final class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.background,
        primary: AppColors.apexGreen,
        secondary: AppColors.energyOrange,
        tertiary: AppColors.cyberBlue,
        onSurface: AppColors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.bold,
          letterSpacing: 2.0,
        ),
        displayMedium: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
        bodyLarge: TextStyle(color: AppColors.white),
        bodyMedium: TextStyle(color: AppColors.textGray),
        labelLarge: TextStyle(
          color: AppColors.apexGreen,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      extensions: const [ApexThemeColors.dark],
    );
  }

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: ApexThemeColors.light.background,
      colorScheme: ColorScheme.light(
        surface: ApexThemeColors.light.background,
        primary: AppColors.apexGreen,
        secondary: AppColors.energyOrange,
        tertiary: AppColors.cyberBlue,
        onSurface: ApexThemeColors.light.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: ApexThemeColors.light.background,
        foregroundColor: ApexThemeColors.light.textPrimary,
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: ApexThemeColors.light.textPrimary,
          fontWeight: FontWeight.bold,
          letterSpacing: 2.0,
        ),
        displayMedium: TextStyle(
          color: ApexThemeColors.light.textPrimary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
        bodyLarge: TextStyle(color: ApexThemeColors.light.textPrimary),
        bodyMedium: TextStyle(color: ApexThemeColors.light.textSecondary),
        // Task 6 full-repo re-sweep: this file wasn't touched by Tasks 0-5.
        // Raw apexGreen here is only 2.28:1 vs white (fails both the 3:1
        // large-text bar this bold labelLarge style qualifies for, and
        // 4.5:1 normal-text) — same Class-C gap as every other
        // apexGreen-as-foreground call site on this branch. Swapped to the
        // derived on-container tone; Dark keeps raw apexGreen unchanged.
        labelLarge: TextStyle(
          color: ApexThemeColors.light.greenOnContainerLight,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      extensions: const [ApexThemeColors.light],
    );
  }
}
