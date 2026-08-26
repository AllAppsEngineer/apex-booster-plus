import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../theme/apex_theme_colors.dart';

/// Shared decoration factory for gamer cards.
/// Neo-skeuomorphism medium + glassmorphism sutil.
/// Split into [elevated] (outer shadow) + [surface] (inner gradient/border)
/// so [ClipRRect] can clip content without clipping the outer shadow.
abstract final class ApexCardDecoration {
  /// Outer wrapper decoration — depth shadows only, transparent fill.
  /// Use as decoration on a Container that wraps a [ClipRRect].
  ///
  /// [context] is optional for back-compat with call sites not yet migrated;
  /// when null (or brightness is Dark), behavior is byte-for-byte identical
  /// to the original heavy Dark shadow. When brightness is Light, a short,
  /// low-opacity shadow is used instead — the border does most of the
  /// separation work; the shadow only adds a soft contact hint.
  static BoxDecoration elevated({
    BuildContext? context,
    Color? accentGlow,
    double radius = 8,
  }) {
    final isDark = context == null || Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          // Primary depth — card rises sharply from surface
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 24,
            offset: const Offset(0, 10),
            spreadRadius: -4,
          ),
          // Secondary ambient halo — widens perceived depth
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 44,
            offset: const Offset(0, 5),
            spreadRadius: -12,
          ),
          if (accentGlow != null)
            BoxShadow(
              color: accentGlow.withValues(alpha: 0.22),
              blurRadius: 28,
              spreadRadius: -6,
              offset: const Offset(0, 3),
            ),
        ],
      );
    }
    // Light: short, low-opacity, controlled — mission §3. Border does most of
    // the separation; shadow only adds a soft contact hint, never a heavy
    // drop shadow.
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 8,
          offset: const Offset(0, 2),
          spreadRadius: -2,
        ),
        if (accentGlow != null)
          BoxShadow(
            color: accentGlow.withValues(alpha: 0.14),
            blurRadius: 16,
            spreadRadius: -6,
            offset: const Offset(0, 2),
          ),
      ],
    );
  }

  /// Inner surface decoration — directional gradient + uniform border.
  /// The top-left to bottom-right gradient carries the depth illusion.
  /// Apply inside [ClipRRect] so rounded corners are properly clipped.
  ///
  /// Dark preserva o gradiente translúcido original (regressão zero).
  /// Light usa [ApexThemeColors.cardSurface] como fundo sólido — branco
  /// translúcido sozinho não separa o card do fundo claro o suficiente.
  static BoxDecoration surface(BuildContext context, {double radius = 8}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.white.withValues(alpha: 0.14),
            AppColors.white.withValues(alpha: 0.055),
            AppColors.white.withValues(alpha: 0.018),
          ],
          stops: const [0.0, 0.42, 1.0],
        ),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.15),
          width: 1,
        ),
      );
    }

    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.light;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: colors.cardSurface,
      border: Border.all(color: colors.border, width: 1),
      boxShadow: [
        BoxShadow(
          color: colors.divider.withValues(alpha: 0.6),
          blurRadius: 6,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }
}
