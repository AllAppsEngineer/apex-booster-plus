import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme_mode.dart';

void main() {
  group('AppThemeModeExt.toThemeMode', () {
    test('system maps to ThemeMode.system', () {
      expect(AppThemeMode.system.toThemeMode, ThemeMode.system);
    });

    test('light maps to ThemeMode.light', () {
      expect(AppThemeMode.light.toThemeMode, ThemeMode.light);
    });

    test('dark maps to ThemeMode.dark', () {
      expect(AppThemeMode.dark.toThemeMode, ThemeMode.dark);
    });
  });

  group('AppThemeModeExt.fromName', () {
    test('returns dark for null', () {
      expect(AppThemeModeExt.fromName(null), AppThemeMode.dark);
    });

    test('returns dark for empty string', () {
      expect(AppThemeModeExt.fromName(''), AppThemeMode.dark);
    });

    test('returns dark for unrecognised value', () {
      expect(AppThemeModeExt.fromName('purple'), AppThemeMode.dark);
      expect(AppThemeModeExt.fromName('Light'), AppThemeMode.dark);
    });

    test('roundtrips each AppThemeMode via .name', () {
      for (final mode in AppThemeMode.values) {
        expect(
          AppThemeModeExt.fromName(mode.name),
          mode,
          reason: 'fromName(${mode.name}) should return $mode',
        );
      }
    });
  });

  test('themeModeNotifier defaults to dark', () {
    expect(themeModeNotifier.value, AppThemeMode.dark);
  });
}
