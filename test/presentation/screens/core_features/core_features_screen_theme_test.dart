// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// CoreFeaturesScreen. Ícone de voltar, título e subtítulo usavam AppColors
// fixos (pensados para o Dark). Estes testes fixam o uso dos tokens
// ApexThemeColors em Light e pinam os valores Dark como regressão zero.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/core_features/core_features_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(
    body: CoreFeaturesScreen(mode: OnboardingMode.firstRunOrUpgrade),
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

  testWidgets('CoreFeaturesScreen renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(CoreFeaturesScreen), findsOneWidget);
  });

  testWidgets('CoreFeaturesScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(CoreFeaturesScreen), findsOneWidget);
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
      _colorOf(tester, _s.coreFeaturesTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.coreFeaturesTitle), AppColors.white);
  });

  testWidgets('subtítulo usa textSecondary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.coreFeaturesSubtitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'subtítulo permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.coreFeaturesSubtitle), AppColors.textGray);
  });
}
