import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';

void main() {
  group('AppTheme', () {
    test('dark has Brightness.dark', () {
      expect(AppTheme.dark.brightness, Brightness.dark);
    });

    test('light has Brightness.light', () {
      expect(AppTheme.light.brightness, Brightness.light);
    });

    test('dark registers the ApexThemeColors.dark extension', () {
      expect(AppTheme.dark.extension<ApexThemeColors>(), ApexThemeColors.dark);
    });

    test('light registers the ApexThemeColors.light extension', () {
      expect(
        AppTheme.light.extension<ApexThemeColors>(),
        ApexThemeColors.light,
      );
    });
  });
}
