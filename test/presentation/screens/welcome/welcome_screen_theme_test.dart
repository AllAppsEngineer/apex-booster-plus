// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// WelcomeScreen. Título (APEX BOOSTER+), linha de introdução e o botão
// "Pular" usavam AppColors fixos (pensados para o Dark). Estes testes fixam
// o uso dos tokens ApexThemeColors em Light e pinam os valores Dark como
// regressão zero.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/welcome/welcome_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(
    body: WelcomeScreen(mode: OnboardingMode.firstRunOrUpgrade),
  ),
);

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('WelcomeScreen renderiza em Light sem exceção', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('WelcomeScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('título do app usa greenOnContainerLight em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.appName),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets('título do app permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.appName), AppColors.apexGreen);
  });

  testWidgets('linha de introdução usa textSecondary em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.welcomeIntroLine),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'linha de introdução permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.welcomeIntroLine), AppColors.textGray);
  });

  testWidgets('botão Pular usa textSecondary com alpha em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.welcomeCtaSkip),
      ApexThemeColors.light.textSecondary.withValues(alpha: 0.85),
    );
  });

  testWidgets(
      'botão Pular permanece AppColors.textGray com alpha em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.welcomeCtaSkip),
      AppColors.textGray.withValues(alpha: 0.85),
    );
  });
}
