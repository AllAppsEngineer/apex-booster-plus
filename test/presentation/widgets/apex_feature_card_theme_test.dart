// APEX-FEEDBACK-U4E-PREMIUM Task 5 — verificação do Light theme no
// ApexFeatureCard. Diferente dos demais arquivos desta task, este widget já
// estava migrado (title usa apexColors.textPrimary, subtitle herda
// Theme.textTheme.bodyMedium) desde antes desta sessão — a única mudança
// pendente (threading do `context:` no ApexCardDecoration.elevated) já foi
// feita na Task 0. Este arquivo complementa (não duplica)
// apex_feature_card_test.dart, que já cobre o título; aqui verificamos o
// subtítulo, os elementos Class A vinculados ao accentColor do chamador
// (badge-param precedent, inalterados entre temas) e que o
// `context:` threado de fato produz a sombra curta/baixa-opacidade do Light
// em vez do fallback Dark. ApexFeatureCard é um widget reutilizável sem
// AppStrings próprio — asserções via find.byType(ApexFeatureCard)/decoração
// em vez de apenas find.text(...).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_feature_card.dart';

const _accent = Color(0xFF3B82F6); // cyberBlue — badge-param precedent

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: Scaffold(
    body: ApexFeatureCard(
      badge: 'SCAN',
      title: 'Título',
      subtitle: 'Subtítulo',
      accentColor: _accent,
    ),
  ),
);

BoxDecoration _outerDecoration(WidgetTester tester) =>
    tester.widget<Container>(find.byType(Container).first).decoration
        as BoxDecoration;

void main() {
  testWidgets('ApexFeatureCard renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexFeatureCard), findsOneWidget);
  });

  testWidgets('ApexFeatureCard continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexFeatureCard), findsOneWidget);
  });

  testWidgets('subtítulo herda textSecondary do tema em Light (bodyMedium, já Class A)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pumpAndSettle();
    final subtitle = tester.widget<Text>(find.text('Subtítulo'));
    expect(subtitle.style?.color, ApexThemeColors.light.textSecondary);
  });

  testWidgets(
      'subtítulo permanece AppColors.textGray do tema em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pumpAndSettle();
    final subtitle = tester.widget<Text>(find.text('Subtítulo'));
    expect(subtitle.style?.color, ApexThemeColors.dark.textSecondary);
  });

  testWidgets(
      'chevron do accentColor permanece inalterado entre Light e Dark (Class A, badge-param)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ApexFeatureCard(
            badge: 'SCAN',
            title: 'Título',
            subtitle: 'Subtítulo',
            accentColor: _accent,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final lightIcon = tester.widget<Icon>(
      find.byIcon(Icons.chevron_right_rounded),
    );
    expect(lightIcon.color, _accent.withValues(alpha: 0.55));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ApexFeatureCard(
            badge: 'SCAN',
            title: 'Título',
            subtitle: 'Subtítulo',
            accentColor: _accent,
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final darkIcon = tester.widget<Icon>(
      find.byIcon(Icons.chevron_right_rounded),
    );
    expect(darkIcon.color, lightIcon.color);
  });

  testWidgets(
      'ApexBadge interno usa textPrimary do tema em Light (Task 5 fix propagado)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pumpAndSettle();
    final badgeLabel = tester.widget<Text>(find.text('SCAN'));
    expect(badgeLabel.style?.color, ApexThemeColors.light.textPrimary);
  });

  testWidgets(
      'context: threado produz sombra curta/baixa-opacidade do Light (Task 0)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pumpAndSettle();
    final lightShadows = _outerDecoration(tester).boxShadow!;
    // Light's own base shadow (index 0, before the optional accentGlow one)
    // is short/low-opacity — Task 0's byte-for-byte Dark-fallback branch
    // uses alpha 0.65/blur 24 instead, so this pins the context: param is
    // actually reaching ApexCardDecoration.elevated and not silently no-op.
    expect(lightShadows.first.color.a, closeTo(0.06, 0.001));
    expect(lightShadows.first.blurRadius, 8);
  });

  testWidgets(
      'sombra em Dark permanece a original (alpha 0.65/blur 24, regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pumpAndSettle();
    final darkShadows = _outerDecoration(tester).boxShadow!;
    expect(darkShadows.first.color.a, closeTo(0.65, 0.001));
    expect(darkShadows.first.blurRadius, 24);
  });
}
