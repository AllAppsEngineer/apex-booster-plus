import 'package:flutter/material.dart';

/// App-specific semantic color tokens not modeled by [ColorScheme].
///
/// Registered on `ThemeData.extensions` by `AppTheme.dark`/`AppTheme.light`.
/// Read via `Theme.of(context).extension<ApexThemeColors>()!`.
@immutable
class ApexThemeColors extends ThemeExtension<ApexThemeColors> {
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color textPrimary;
  final Color textSecondary;
  final Color divider;
  final Color border;
  final Color disabled;
  final Color danger;
  final Color cardSurface;
  final Color ringTrack;
  final Color navigationSurface;

  const ApexThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.divider,
    required this.border,
    required this.disabled,
    required this.danger,
    required this.cardSurface,
    required this.ringTrack,
    required this.navigationSurface,
  });

  static const dark = ApexThemeColors(
    background: Color(0xFF080808),
    surface: Color(0xFF111318),
    surfaceElevated: Color(0xFF1A1A1A),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA1A1AA),
    divider: Color(0xFF2A2A2A),
    border: Color(0x14FFFFFF),
    disabled: Color(0xFF555555),
    danger: Color(0xFFFF2A55),
    cardSurface: Color(0xFF14171C),
    ringTrack: Color(0x12FFFFFF),
    navigationSurface: Color(0xFF0A0A0A),
  );

  static const light = ApexThemeColors(
    background: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F0F2),
    textPrimary: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF52525B),
    divider: Color(0xFFE4E4E7),
    border: Color(0x14000000),
    disabled: Color(0xFFA1A1AA),
    danger: Color(0xFFDC2626),
    cardSurface: Color(0xFFFFFFFF),
    ringTrack: Color(0x14000000),
    navigationSurface: Color(0xFFFFFFFF),
  );

  @override
  ApexThemeColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? textPrimary,
    Color? textSecondary,
    Color? divider,
    Color? border,
    Color? disabled,
    Color? danger,
    Color? cardSurface,
    Color? ringTrack,
    Color? navigationSurface,
  }) {
    return ApexThemeColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      disabled: disabled ?? this.disabled,
      danger: danger ?? this.danger,
      cardSurface: cardSurface ?? this.cardSurface,
      ringTrack: ringTrack ?? this.ringTrack,
      navigationSurface: navigationSurface ?? this.navigationSurface,
    );
  }

  @override
  ApexThemeColors lerp(ThemeExtension<ApexThemeColors>? other, double t) {
    if (other is! ApexThemeColors) return this;
    return ApexThemeColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      navigationSurface: Color.lerp(
        navigationSurface,
        other.navigationSurface,
        t,
      )!,
    );
  }
}
