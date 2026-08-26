// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// PermissionsScreen. Ícone de voltar, título, subtítulo, trust message
// (apexGreen itálico) e nota final usavam AppColors fixos (pensados para o
// Dark). Estes testes fixam o uso dos tokens ApexThemeColors em Light e
// pinam os valores Dark como regressão zero.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/permissions/permissions_screen.dart';

final _s = AppStrings(AppLanguage.ptBr);

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(
    body: PermissionsScreen(mode: OnboardingMode.firstRunOrUpgrade),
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

  testWidgets('PermissionsScreen renderiza em Light sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(PermissionsScreen), findsOneWidget);
  });

  testWidgets('PermissionsScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(PermissionsScreen), findsOneWidget);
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
      _colorOf(tester, _s.permissionsTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.permissionsTitle), AppColors.white);
  });

  testWidgets('mensagem de confiança usa greenOnContainerLight em Light', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.permissionsTrustMessage),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets(
      'mensagem de confiança permanece apexGreen com alpha em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.permissionsTrustMessage),
      AppColors.apexGreen.withValues(alpha: 0.7),
    );
  });

  testWidgets('nota final usa textSecondary em Light', (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(seconds: 1));
    expect(
      _colorOf(tester, _s.permissionsReadyInfoNote),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'nota final permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(_colorOf(tester, _s.permissionsReadyInfoNote), AppColors.textGray);
  });
}
