import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme_mode.dart';

/// Persists and restores the selected [AppThemeMode] via SharedPreferences.
///
/// Key: [_key]. Value: the enum [name] (e.g. 'system', 'light', 'dark').
/// Falls back to [AppThemeMode.dark] when the stored value is absent or
/// invalid. No heuristic based on other preference keys is used — every
/// install (new, upgraded or restored) without an explicit choice sees dark.
class ThemeModeService {
  static const _key = 'apex_theme_mode';

  final SharedPreferences _prefs;

  const ThemeModeService(this._prefs);

  /// Reads the stored theme choice. Returns [AppThemeMode.dark] when absent
  /// or if the stored value no longer maps to a valid [AppThemeMode].
  AppThemeMode load() {
    final saved = _prefs.getString(_key);
    return AppThemeModeExt.fromName(saved);
  }

  /// Writes [mode] so it survives app restarts.
  Future<void> save(AppThemeMode mode) => _prefs.setString(_key, mode.name);
}
