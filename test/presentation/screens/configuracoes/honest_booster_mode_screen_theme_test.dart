// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// HonestBoosterModeScreen. Header (ícone + título), IntroBox (texto) e cada
// FaqItem (divider, pergunta em apexGreen, resposta) usavam AppColors fixos
// (pensados para o Dark), além de um vazamento de Scaffold.backgroundColor
// hardcoded. Estes testes fixam o uso dos tokens ApexThemeColors em Light e
// pinam os valores Dark como regressão zero.
//
// O ícone "verified_outlined" da IntroBox usa cyberBlue como foreground e
// permanece intencionalmente não migrado (CONCERN, cyberBlue não tem token
// derivado autorizado) — não testado aqui, deferido à auditoria da Task 6.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/configuracoes/honest_booster_mode_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) =>
    MaterialApp(theme: theme, home: const HonestBoosterModeScreen());

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon).first).color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('HonestBoosterModeScreen renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(HonestBoosterModeScreen), findsOneWidget);
  });

  testWidgets(
      'HonestBoosterModeScreen continua renderizando em Dark sem exceção',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(HonestBoosterModeScreen), findsOneWidget);
  });

  testWidgets('fundo do Scaffold segue scaffoldBackgroundColor em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ApexThemeColors.light.background);
  });

  testWidgets(
      'fundo do Scaffold permanece Color(0xFF050505) em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF050505));
  });

  testWidgets('título do header usa textPrimary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.honestBoosterScreenTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('título do header permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.honestBoosterScreenTitle), AppColors.white);
  });

  testWidgets('ícone de voltar usa textPrimary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _iconColor(tester, Icons.arrow_back_ios_new_rounded),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('texto do IntroBox usa textSecondary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.honestBoosterIntro),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'texto do IntroBox permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.honestBoosterIntro), AppColors.textGray);
  });

  testWidgets('pergunta do FAQ usa greenOnContainerLight em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.honestBoosterQ1),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets(
      'pergunta do FAQ permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.honestBoosterQ1), AppColors.apexGreen);
  });

  testWidgets('resposta do FAQ usa textSecondary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.honestBoosterA1),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets('divider do FAQ usa colors.divider em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    final divider = tester.widget<Divider>(find.byType(Divider).first);
    expect(divider.color, ApexThemeColors.light.divider);
  });

  testWidgets(
      'divider do FAQ permanece Color(0xFF1E1E1E) em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    final divider = tester.widget<Divider>(find.byType(Divider).first);
    expect(divider.color, const Color(0xFF1E1E1E));
  });
}
