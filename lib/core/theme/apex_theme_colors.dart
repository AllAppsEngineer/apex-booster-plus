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
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color greenContainer;
  final Color blueContainer;
  final Color orangeContainer;
  final Color dangerContainer;

  /// Light-only derived tone for FOREGROUND text/icons directly on a light
  /// surface, used ONLY where AppColors.apexGreen itself fails its applicable
  /// WCAG bar (2.28:1 on white — see plan Design Decision). Never use this as
  /// a background/accent/container/state/branding fill; AppColors.apexGreen
  /// remains the brand color for those. Not used in Dark.
  final Color greenOnContainerLight;

  /// Same rule as [greenOnContainerLight], for AppColors.energyOrange
  /// (2.80:1 on white). Not used in Dark.
  final Color orangeOnContainerLight;

  /// Light-only derived tone for FOREGROUND text/icons directly on a light
  /// surface, used ONLY where AppColors.cyberBlue itself fails its applicable
  /// WCAG bar (3.68:1 on white — clears 3:1 icon/large-text but fails 4.5:1
  /// normal-text). Never use this as a background/accent/container/state/
  /// branding fill; AppColors.cyberBlue remains the brand color for those.
  /// Not used in Dark.
  final Color blueOnContainerLight;

  /// Same rule as [blueOnContainerLight], for AppColors.apexNeonRed (3.68:1
  /// on white — same gap). Not used in Dark.
  final Color neonRedOnContainerLight;

  /// Light-only derived tone for FOREGROUND icons directly on a light
  /// surface, used ONLY where AppColors.neonCyan itself fails its
  /// applicable WCAG bar (1.54:1 on white — fails even the 3:1 icon bar;
  /// TASK-6B-NEON-CONTRAST-CLOSURE). Never use this as a background/accent/
  /// container/state/branding fill; AppColors.neonCyan remains the brand
  /// color for those. Not used in Dark.
  final Color neonCyanOnContainerLight;

  /// Light-only derived tone for FOREGROUND icon+text directly on a light
  /// surface, used ONLY where AppColors.neonLime itself fails its
  /// applicable WCAG bar (1.21:1 on white — fails even the 3:1 icon bar;
  /// TASK-6B-NEON-CONTRAST-CLOSURE). Never use this as a background/accent/
  /// container/state/branding fill; AppColors.neonLime remains the brand
  /// color for those. Not used in Dark.
  final Color neonLimeOnContainerLight;

  /// Light-only derived tone for FOREGROUND icon+text directly on a light
  /// surface, used ONLY where AppColors.neonMagenta itself fails its
  /// applicable WCAG bar (3.20:1 on white — clears 3:1 icon/large-text but
  /// fails 4.5:1 normal-text; TASK-6B-NEON-CONTRAST-CLOSURE). Never use
  /// this as a background/accent/container/state/branding fill;
  /// AppColors.neonMagenta remains the brand color for those. Not used in
  /// Dark.
  final Color neonMagentaOnContainerLight;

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
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.greenContainer,
    required this.blueContainer,
    required this.orangeContainer,
    required this.dangerContainer,
    required this.greenOnContainerLight,
    required this.orangeOnContainerLight,
    required this.blueOnContainerLight,
    required this.neonRedOnContainerLight,
    required this.neonCyanOnContainerLight,
    required this.neonLimeOnContainerLight,
    required this.neonMagentaOnContainerLight,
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
    surfaceContainerLow: Color(0xFF0D0D0D), // between background 080808 and surface 111318
    surfaceContainer: Color(0xFF14171C), // == existing cardSurface
    surfaceContainerHigh: Color(0xFF1A1A1A), // == existing surfaceElevated
    greenContainer: Color(0xFF193322),
    blueContainer: Color(0xFF17263F),
    orangeContainer: Color(0xFF3A2A1C),
    dangerContainer: Color(0xFF3A1C22),
    greenOnContainerLight: Color(0xFF22C55E), // == AppColors.apexGreen, unused in Dark UI
    orangeOnContainerLight: Color(0xFFF97316), // == AppColors.energyOrange, unused in Dark UI
    blueOnContainerLight: Color(0xFF3B82F6), // == AppColors.cyberBlue, unused in Dark UI
    neonRedOnContainerLight: Color(0xFFFF2A55), // == AppColors.apexNeonRed, unused in Dark UI
    neonCyanOnContainerLight: Color(0xFF00E5FF), // == AppColors.neonCyan, unused in Dark UI
    neonLimeOnContainerLight: Color(0xFFB7FF2A), // == AppColors.neonLime, unused in Dark UI
    neonMagentaOnContainerLight: Color(0xFFFF2BD6), // == AppColors.neonMagenta, unused in Dark UI
  );

  static const light = ApexThemeColors(
    background: Color(0xFFF2F3F5), // was F5F5F7 — cooler, slightly deeper off-white
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F0F2),
    textPrimary: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF52525B),
    divider: Color(0xFFE4E4E7),
    border: Color(0x14000000),
    // APEX-FEEDBACK-U4E1: A1A1AA tinha só 2.56:1 contra cardSurface — CTA
    // desabilitado ficava quase invisível no Light. 71717A sobe para 4.83:1
    // (perceptível) mantendo-se visivelmente mais apagado que textSecondary
    // (7.73:1), então o estado "desabilitado" continua distinguível do texto
    // normal. Dark (0xFF555555) não foi alterado.
    disabled: Color(0xFF71717A),
    danger: Color(0xFFDC2626),
    cardSurface: Color(0xFFFFFFFF),
    ringTrack: Color(0x14000000),
    navigationSurface: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F7F9), // subtle lift above background — section wraps, grouped surfaces sitting just above the page, still short of full white
    surfaceContainer: Color(0xFFFFFFFF), // == cardSurface, standard cards
    surfaceContainerHigh: Color(0xFFFFFFFF), // dialogs/sheets/priority cards — same fill, differentiated via border+shadow
    greenContainer: Color(0xFFE4F8EC),
    blueContainer: Color(0xFFE7F0FE),
    orangeContainer: Color(0xFFFEEEE3),
    dangerContainer: Color(0xFFFBE5E5),
    greenOnContainerLight: Color(0xFF16803D), // 5.01:1 vs white — clears 4.5:1 normal-text bar
    orangeOnContainerLight: Color(0xFFB35310), // 5.05:1 vs white — clears 4.5:1 normal-text bar
    blueOnContainerLight: Color(0xFF316CCC), // 5.06:1 vs white — clears 4.5:1 normal-text bar
    neonRedOnContainerLight: Color(0xFFD52347), // 5.05:1 vs white — clears 4.5:1 normal-text bar
    neonCyanOnContainerLight: Color(0xFF007A88), // 5.07:1 vs white — clears 4.5:1 normal-text bar
    neonLimeOnContainerLight: Color(0xFF577914), // 5.06:1 vs white — clears 4.5:1 normal-text bar
    neonMagentaOnContainerLight: Color(0xFFC621A6), // 5.04:1 vs white — clears 4.5:1 normal-text bar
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
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? greenContainer,
    Color? blueContainer,
    Color? orangeContainer,
    Color? dangerContainer,
    Color? greenOnContainerLight,
    Color? orangeOnContainerLight,
    Color? blueOnContainerLight,
    Color? neonRedOnContainerLight,
    Color? neonCyanOnContainerLight,
    Color? neonLimeOnContainerLight,
    Color? neonMagentaOnContainerLight,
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
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      greenContainer: greenContainer ?? this.greenContainer,
      blueContainer: blueContainer ?? this.blueContainer,
      orangeContainer: orangeContainer ?? this.orangeContainer,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      greenOnContainerLight: greenOnContainerLight ?? this.greenOnContainerLight,
      orangeOnContainerLight:
          orangeOnContainerLight ?? this.orangeOnContainerLight,
      blueOnContainerLight: blueOnContainerLight ?? this.blueOnContainerLight,
      neonRedOnContainerLight:
          neonRedOnContainerLight ?? this.neonRedOnContainerLight,
      neonCyanOnContainerLight:
          neonCyanOnContainerLight ?? this.neonCyanOnContainerLight,
      neonLimeOnContainerLight:
          neonLimeOnContainerLight ?? this.neonLimeOnContainerLight,
      neonMagentaOnContainerLight:
          neonMagentaOnContainerLight ?? this.neonMagentaOnContainerLight,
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
      surfaceContainerLow: Color.lerp(
        surfaceContainerLow,
        other.surfaceContainerLow,
        t,
      )!,
      surfaceContainer: Color.lerp(
        surfaceContainer,
        other.surfaceContainer,
        t,
      )!,
      surfaceContainerHigh: Color.lerp(
        surfaceContainerHigh,
        other.surfaceContainerHigh,
        t,
      )!,
      greenContainer: Color.lerp(greenContainer, other.greenContainer, t)!,
      blueContainer: Color.lerp(blueContainer, other.blueContainer, t)!,
      orangeContainer: Color.lerp(orangeContainer, other.orangeContainer, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      greenOnContainerLight: Color.lerp(
        greenOnContainerLight,
        other.greenOnContainerLight,
        t,
      )!,
      orangeOnContainerLight: Color.lerp(
        orangeOnContainerLight,
        other.orangeOnContainerLight,
        t,
      )!,
      blueOnContainerLight: Color.lerp(
        blueOnContainerLight,
        other.blueOnContainerLight,
        t,
      )!,
      neonRedOnContainerLight: Color.lerp(
        neonRedOnContainerLight,
        other.neonRedOnContainerLight,
        t,
      )!,
      neonCyanOnContainerLight: Color.lerp(
        neonCyanOnContainerLight,
        other.neonCyanOnContainerLight,
        t,
      )!,
      neonLimeOnContainerLight: Color.lerp(
        neonLimeOnContainerLight,
        other.neonLimeOnContainerLight,
        t,
      )!,
      neonMagentaOnContainerLight: Color.lerp(
        neonMagentaOnContainerLight,
        other.neonMagentaOnContainerLight,
        t,
      )!,
    );
  }
}
