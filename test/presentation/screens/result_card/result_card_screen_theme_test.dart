// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// ResultCardScreen. Header (ícone + título) e o estado de erro (ícone,
// título, descrição) usavam AppColors fixos (pensados para o Dark), além de
// um vazamento de Scaffold.backgroundColor hardcoded. Estes testes fixam o
// uso dos tokens ApexThemeColors em Light e pinam os valores Dark como
// regressão zero.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/result_card/result_card_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) =>
    MaterialApp(theme: theme, home: const ResultCardScreen(session: null));

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('ResultCardScreen (erro) renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(tester.takeException(), isNull);
    expect(find.byType(ResultCardScreen), findsOneWidget);
  });

  testWidgets(
      'ResultCardScreen (erro) continua renderizando em Dark sem exceção',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(tester.takeException(), isNull);
    expect(find.byType(ResultCardScreen), findsOneWidget);
  });

  testWidgets('fundo do Scaffold segue scaffoldBackgroundColor em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ApexThemeColors.light.background);
  });

  testWidgets(
      'fundo do Scaffold permanece Color(0xFF050505) em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF050505));
  });

  testWidgets('título do header usa textPrimary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(
      _colorOf(tester, _s.resultCardHeaderLabel),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('título do header permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(_colorOf(tester, _s.resultCardHeaderLabel), AppColors.white);
  });

  testWidgets('ícone de voltar do header usa textPrimary em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(
      _iconColor(tester, Icons.arrow_back_ios_new_rounded),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('ícone de erro usa textSecondary com alpha em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(
      _iconColor(tester, Icons.search_off_rounded),
      ApexThemeColors.light.textSecondary.withValues(alpha: 0.6),
    );
  });

  testWidgets(
      'ícone de erro permanece AppColors.textGray com alpha em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(
      _iconColor(tester, Icons.search_off_rounded),
      AppColors.textGray.withValues(alpha: 0.6),
    );
  });

  testWidgets('título do erro usa textPrimary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(
      _colorOf(tester, _s.resultCardErrorTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('descrição do erro usa textSecondary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    expect(
      _colorOf(tester, _s.resultCardErrorDesc),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'descrição do erro permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    expect(_colorOf(tester, _s.resultCardErrorDesc), AppColors.textGray);
  });
}
