// APEX-FEEDBACK-U4E1 — correção de contraste do Light Theme na BibliotecaTab.
// Título, subtítulo e o empty state usavam AppColors.white/textGray fixos
// (pensados para o Dark) — quase invisíveis sobre o fundo Light. Estes
// testes fixam o uso dos tokens ApexThemeColors (textPrimary/textSecondary)
// em Light e pinam os valores Dark como regressão zero.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/biblioteca_tab.dart';

final _s = AppStrings(AppLanguage.ptBr);

void _primeEmptyLibrary() {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode(<Map<String, dynamic>>[]),
  });
}

Future<void> _pumpBibliotecaTab(WidgetTester tester, ThemeData theme) async {
  _primeEmptyLibrary();
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const Scaffold(body: BibliotecaTab(isActive: true)),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() => languageNotifier.value = AppLanguage.ptBr);
  tearDown(() => languageNotifier.value = AppLanguage.ptBr);

  testWidgets('BibliotecaTab renderiza em Light sem exceção', (tester) async {
    await _pumpBibliotecaTab(tester, AppTheme.light);
    expect(tester.takeException(), isNull);
    expect(find.byType(BibliotecaTab), findsOneWidget);
  });

  testWidgets('BibliotecaTab continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await _pumpBibliotecaTab(tester, AppTheme.dark);
    expect(tester.takeException(), isNull);
    expect(find.byType(BibliotecaTab), findsOneWidget);
  });

  testWidgets('título usa textPrimary do tema em Light', (tester) async {
    await _pumpBibliotecaTab(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.libraryTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('subtítulo usa textSecondary do tema em Light', (tester) async {
    await _pumpBibliotecaTab(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.librarySubtitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await _pumpBibliotecaTab(tester, AppTheme.dark);
    expect(_colorOf(tester, _s.libraryTitle), AppColors.white);
  });

  testWidgets('empty state usa token Light adequado (título e descrição)', (
    tester,
  ) async {
    await _pumpBibliotecaTab(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.libraryEmptyTitle),
      ApexThemeColors.light.textPrimary,
    );
    expect(
      _colorOf(tester, _s.libraryEmptyDesc),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
    'empty card usa cardSurface sólido em Light (não gradiente translúcido)',
    (tester) async {
      await _pumpBibliotecaTab(tester, AppTheme.light);
      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.text(_s.libraryEmptyTitle),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.gradient, isNull);
      expect(decoration.color, ApexThemeColors.light.cardSurface);
    },
  );

  testWidgets(
    'empty card Dark continua com o gradiente translúcido original (regressão zero)',
    (tester) async {
      await _pumpBibliotecaTab(tester, AppTheme.dark);
      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.text(_s.libraryEmptyTitle),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.gradient, isNotNull);
      expect(decoration.color, isNull);
    },
  );
}
