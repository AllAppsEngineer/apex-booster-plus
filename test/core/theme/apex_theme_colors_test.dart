import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';

double _relativeLuminance(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r);
  final g = lin(c.g);
  final b = lin(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrast(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('ApexThemeColors.dark stays frozen', () {
    test('legacy fields unchanged', () {
      expect(ApexThemeColors.dark.background, const Color(0xFF080808));
      expect(ApexThemeColors.dark.surface, const Color(0xFF111318));
      expect(ApexThemeColors.dark.surfaceElevated, const Color(0xFF1A1A1A));
      expect(ApexThemeColors.dark.textPrimary, const Color(0xFFFFFFFF));
      expect(ApexThemeColors.dark.textSecondary, const Color(0xFFA1A1AA));
      expect(ApexThemeColors.dark.divider, const Color(0xFF2A2A2A));
      expect(ApexThemeColors.dark.border, const Color(0x14FFFFFF));
      expect(ApexThemeColors.dark.disabled, const Color(0xFF555555));
      expect(ApexThemeColors.dark.danger, const Color(0xFFFF2A55));
      expect(ApexThemeColors.dark.cardSurface, const Color(0xFF14171C));
      expect(ApexThemeColors.dark.ringTrack, const Color(0x12FFFFFF));
      expect(ApexThemeColors.dark.navigationSurface, const Color(0xFF0A0A0A));
    });

    test('new tokens have coherent Dark ladder values', () {
      expect(ApexThemeColors.dark.surfaceContainerLow, const Color(0xFF0D0D0D));
      expect(ApexThemeColors.dark.surfaceContainer, const Color(0xFF14171C));
      expect(ApexThemeColors.dark.surfaceContainerHigh, const Color(0xFF1A1A1A));
      expect(ApexThemeColors.dark.greenContainer, const Color(0xFF193322));
      expect(ApexThemeColors.dark.blueContainer, const Color(0xFF17263F));
      expect(ApexThemeColors.dark.orangeContainer, const Color(0xFF3A2A1C));
      expect(ApexThemeColors.dark.dangerContainer, const Color(0xFF3A1C22));
      expect(ApexThemeColors.dark.greenOnContainerLight, const Color(0xFF22C55E));
      expect(ApexThemeColors.dark.orangeOnContainerLight, const Color(0xFFF97316));
    });
  });

  group('Light surface ladder', () {
    test('background < surfaceContainerLow < surfaceContainer in perceived depth', () {
      final bg = _relativeLuminance(ApexThemeColors.light.background);
      final low = _relativeLuminance(ApexThemeColors.light.surfaceContainerLow);
      final container = _relativeLuminance(ApexThemeColors.light.surfaceContainer);
      expect(low, greaterThan(bg));
      expect(container, greaterThanOrEqualTo(low));
    });
  });

  group('Light brand on-container contrast (WCAG 2.1) — foreground-use bars', () {
    // Both derived tones are tuned to clear 4.5:1 (normal text) so the same
    // token is safe whether the call site ends up using it as body text
    // (needs 4.5:1), large text (needs 3:1), or an icon/control (needs 3:1).
    test('greenOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.greenOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('orangeOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.orangeOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('official apexGreen/energyOrange fail 4.5:1 on white (why the derived tones exist)', () {
      expect(_contrast(const Color(0xFF22C55E), Colors.white), lessThan(4.5));
      expect(_contrast(const Color(0xFFF97316), Colors.white), lessThan(4.5));
    });
    test('cyberBlue and danger already clear 3:1 unmodified (icon/large-text bar)', () {
      expect(_contrast(const Color(0xFF3B82F6), Colors.white), greaterThanOrEqualTo(3.0));
      expect(_contrast(ApexThemeColors.light.danger, Colors.white), greaterThanOrEqualTo(3.0));
    });
    test('blueOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.blueOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('neonRedOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.neonRedOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('official cyberBlue/apexNeonRed fail 4.5:1 on white (why the derived tones exist)', () {
      expect(_contrast(const Color(0xFF3B82F6), Colors.white), lessThan(4.5));
      expect(_contrast(const Color(0xFFFF2A55), Colors.white), lessThan(4.5));
    });
    test('cyberBlue and apexNeonRed already clear 3:1 unmodified (icon/large-text bar)', () {
      expect(_contrast(const Color(0xFF3B82F6), Colors.white), greaterThanOrEqualTo(3.0));
      expect(_contrast(const Color(0xFFFF2A55), Colors.white), greaterThanOrEqualTo(3.0));
    });
  });

  // TASK-6B-NEON-CONTRAST-CLOSURE — closes the Task 6 report's residual
  // finding for the 4 preparation_panel.dart neon accents. Only 3 of the 4
  // fail their applicable bar as actually used (icon-only for chips, both
  // icon+text for badges), so only 3 derived tokens were authored —
  // neonViolet is deliberately absent below (see the "already clears 3:1"
  // test), per the minimal-token instruction.
  group('Light neon on-container contrast (WCAG 2.1) — Task 6B closure', () {
    test('neonCyanOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.neonCyanOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('neonLimeOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.neonLimeOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('neonMagentaOnContainerLight clears 4.5:1 on white (normal-text bar)', () {
      expect(_contrast(ApexThemeColors.light.neonMagentaOnContainerLight, Colors.white),
          greaterThanOrEqualTo(4.5));
    });
    test('official neonCyan/neonLime fail even the 3:1 icon bar on white (why the derived tones exist)', () {
      expect(_contrast(const Color(0xFF00E5FF), Colors.white), lessThan(3.0));
      expect(_contrast(const Color(0xFFB7FF2A), Colors.white), lessThan(3.0));
    });
    test('official neonMagenta clears 3:1 but fails 4.5:1 on white (why its derived tone exists)', () {
      final c = _contrast(const Color(0xFFFF2BD6), Colors.white);
      expect(c, greaterThanOrEqualTo(3.0));
      expect(c, lessThan(4.5));
    });
    test('official neonViolet already clears 3:1 on white unmodified (no derived token needed)', () {
      expect(_contrast(const Color(0xFF9B5CFF), Colors.white), greaterThanOrEqualTo(3.0));
    });
    test('Dark tokens mirror the official neon hexes unchanged (unused in Dark UI)', () {
      expect(ApexThemeColors.dark.neonCyanOnContainerLight, const Color(0xFF00E5FF));
      expect(ApexThemeColors.dark.neonLimeOnContainerLight, const Color(0xFFB7FF2A));
      expect(ApexThemeColors.dark.neonMagentaOnContainerLight, const Color(0xFFFF2BD6));
    });
  });
}
