// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// HowItWorksScreen. Ícone de voltar, título e linha de introdução do fluxo
// usavam AppColors fixos (pensados para o Dark). Estes testes fixam o uso
// dos tokens ApexThemeColors em Light e pinam os valores Dark como
// regressão zero.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/how_it_works/how_it_works_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(
    body: HowItWorksScreen(mode: OnboardingMode.firstRunOrUpgrade),
  ),
);

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

Color? _backIconColor(WidgetTester tester) =>
    tester.widget<Icon>(find.byIcon(Icons.arrow_back_ios)).color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('HowItWorksScreen renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(HowItWorksScreen), findsOneWidget);
  });

  testWidgets('HowItWorksScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(HowItWorksScreen), findsOneWidget);
  });

  testWidgets('ícone de voltar usa greenOnContainerLight em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _backIconColor(tester),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets(
      'ícone de voltar permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_backIconColor(tester), AppColors.apexGreen);
  });

  testWidgets('título usa textPrimary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.howItWorksTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.howItWorksTitle), AppColors.white);
  });

  testWidgets('introdução do fluxo usa textSecondary em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.howItWorksFlowIntro),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'introdução do fluxo permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.howItWorksFlowIntro), AppColors.textGray);
  });
}
