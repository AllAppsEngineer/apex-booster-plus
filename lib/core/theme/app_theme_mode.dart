import 'package:flutter/material.dart';

/// User-facing theme preference: follow the OS, or force light/dark.
enum AppThemeMode { system, light, dark }

extension AppThemeModeExt on AppThemeMode {
  /// Resolves this preference to the [ThemeMode] consumed by [MaterialApp].
  ThemeMode get toThemeMode => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  /// Parses a stored enum [name] back to an [AppThemeMode].
  /// Falls back to [AppThemeMode.dark] for null or unrecognised values —
  /// existing users must never see an unannounced theme change.
  static AppThemeMode fromName(String? name) {
    if (name == null) return AppThemeMode.dark;
    for (final mode in AppThemeMode.values) {
      if (mode.name == name) return mode;
    }
    return AppThemeMode.dark;
  }
}

/// Global notifier for the active theme mode preference.
///
/// Initialized in [main] from [ThemeModeService] before [runApp].
/// [ApexBoosterApp] listens to this and rebuilds [MaterialApp] on each
/// change, propagating theme/darkTheme/themeMode to the whole app.
final ValueNotifier<AppThemeMode> themeModeNotifier =
    ValueNotifier<AppThemeMode>(AppThemeMode.dark);
