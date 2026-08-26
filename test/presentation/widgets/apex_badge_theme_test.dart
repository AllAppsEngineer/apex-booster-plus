// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme no ApexBadge.
// O label sempre usava Colors.white fixo, que ficava quase invisível em
// Light (o fundo do badge é apenas um tint translúcido do accentColor sobre
// o fundo ambiente claro). Estes testes fixam o uso de textPrimary em Light
// e pinam o valor Dark (Colors.white) como regressão zero. ApexBadge é um
// widget reutilizável sem AppStrings próprio — asserções via
// find.byType(ApexBadge) em vez de find.text(...).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_badge.dart';

Widget _wrap(ThemeData theme, {Color color = const Color(0xFF22C55E)}) =>
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Center(child: ApexBadge(label: 'SCAN', color: color)),
      ),
    );

Color? _labelColor(WidgetTester tester) =>
    tester
        .widget<Text>(
          find.descendant(
            of: find.byType(ApexBadge),
            matching: find.byType(Text),
          ),
        )
        .style
        ?.color;

void main() {
  testWidgets('ApexBadge renderiza em Light sem exceção', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexBadge), findsOneWidget);
  });

  testWidgets('ApexBadge continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexBadge), findsOneWidget);
  });

  testWidgets('label usa textPrimary do tema em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(_labelColor(tester), ApexThemeColors.light.textPrimary);
  });

  testWidgets('label permanece Colors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(_labelColor(tester), Colors.white);
  });

  testWidgets(
      'label usa textPrimary em Light independente do accentColor (cyberBlue)',
      (tester) async {
    await tester.pumpWidget(
      _wrap(AppTheme.light, color: const Color(0xFF3B82F6)),
    );
    expect(_labelColor(tester), ApexThemeColors.light.textPrimary);
  });

  testWidgets(
      'gradiente/borda/sombra do badge permanecem no accentColor bruto em Light (Class A)',
      (tester) async {
    await tester.pumpWidget(
      _wrap(AppTheme.light, color: const Color(0xFF3B82F6)),
    );
    final decoration =
        tester.widget<Container>(find.byType(Container).first).decoration
            as BoxDecoration;
    final gradientColors = (decoration.gradient as LinearGradient).colors;
    expect(gradientColors.first.r, const Color(0xFF3B82F6).r);
    expect(gradientColors.first.g, const Color(0xFF3B82F6).g);
    expect(gradientColors.first.b, const Color(0xFF3B82F6).b);
  });
}
