import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/theme/app_theme_mode.dart';
import 'package:apex_booster_plus/core/theme/theme_mode_service.dart';

void main() {
  group('ThemeModeService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('load returns dark when nothing is saved', () async {
      final prefs = await SharedPreferences.getInstance();
      expect(ThemeModeService(prefs).load(), AppThemeMode.dark);
    });

    test('load returns dark for invalid stored value', () async {
      SharedPreferences.setMockInitialValues({'apex_theme_mode': 'purple'});
      final prefs = await SharedPreferences.getInstance();
      expect(ThemeModeService(prefs).load(), AppThemeMode.dark);
    });

    test('load returns dark for empty stored value', () async {
      SharedPreferences.setMockInitialValues({'apex_theme_mode': ''});
      final prefs = await SharedPreferences.getInstance();
      expect(ThemeModeService(prefs).load(), AppThemeMode.dark);
    });

    test('save and load roundtrip for system', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = ThemeModeService(prefs);
      await service.save(AppThemeMode.system);
      expect(service.load(), AppThemeMode.system);
    });

    test('save and load roundtrip for light', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = ThemeModeService(prefs);
      await service.save(AppThemeMode.light);
      expect(service.load(), AppThemeMode.light);
    });

    test('save and load roundtrip for dark', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = ThemeModeService(prefs);
      await service.save(AppThemeMode.dark);
      expect(service.load(), AppThemeMode.dark);
    });

    test('overwriting light with system returns system on next load', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = ThemeModeService(prefs);
      await service.save(AppThemeMode.light);
      await service.save(AppThemeMode.system);
      expect(service.load(), AppThemeMode.system);
    });
  });
}
