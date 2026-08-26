import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_ring.dart';

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(body: ApexRing(progress: 0.5, reducedMotion: true)),
);

Color _trackColorOf(WidgetTester tester) {
  final painter =
      (tester.widget(find.byType(CustomPaint).last) as CustomPaint).painter;
  return (painter as dynamic).trackColor as Color;
}

void main() {
  testWidgets('ApexRing renders in Dark without exception', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ApexRing renders in Light without exception', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ApexRing track color uses ApexThemeColors.dark.ringTrack in Dark',
    (tester) async {
      await tester.pumpWidget(_wrap(AppTheme.dark));
      await tester.pump(const Duration(milliseconds: 150));
      expect(_trackColorOf(tester), ApexThemeColors.dark.ringTrack);
    },
  );

  testWidgets(
    'ApexRing track color uses ApexThemeColors.light.ringTrack in Light',
    (tester) async {
      await tester.pumpWidget(_wrap(AppTheme.light));
      await tester.pump(const Duration(milliseconds: 150));
      expect(_trackColorOf(tester), ApexThemeColors.light.ringTrack);
    },
  );
}
