import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_feature_card.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

Widget _wrapThemed(Widget child, ThemeData theme) => MaterialApp(
  theme: theme,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('ApexFeatureCard sem onTap não reage ao toque', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        ApexFeatureCard(
          badge: 'BIB',
          title: 'Biblioteca Gamer',
          subtitle: 'subtitulo',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ApexFeatureCard), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tapped, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ApexFeatureCard com onTap dispara callback ao toque', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        ApexFeatureCard(
          badge: 'BIB',
          title: 'Biblioteca Gamer',
          subtitle: 'subtitulo',
          onTap: () => tapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ApexFeatureCard), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ApexFeatureCard title uses textPrimary token in Dark', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapThemed(
        const ApexFeatureCard(
          badge: 'BIB',
          title: 'Biblioteca Gamer',
          subtitle: 'subtitulo',
        ),
        AppTheme.dark,
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Biblioteca Gamer'));
    expect(title.style?.color, ApexThemeColors.dark.textPrimary);
  });

  testWidgets('ApexFeatureCard title uses textPrimary token in Light', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapThemed(
        const ApexFeatureCard(
          badge: 'BIB',
          title: 'Biblioteca Gamer',
          subtitle: 'subtitulo',
        ),
        AppTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Biblioteca Gamer'));
    expect(title.style?.color, ApexThemeColors.light.textPrimary);
    expect(tester.takeException(), isNull);
  });
}
