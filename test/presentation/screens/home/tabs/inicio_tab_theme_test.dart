// APEX-FEEDBACK-U4E1 — correção de contraste do Light Theme na InicioTab.
// Antes, título/subtítulo/empty-hint usavam AppColors.white/textGray fixos
// (pensados para o Dark), resultando em ~1.09:1 e ~2.35:1 de contraste sobre
// o fundo Light — praticamente invisíveis. Estes testes fixam o uso dos
// tokens ApexThemeColors (textPrimary/textSecondary) em Light e pinam os
// valores Dark como regressão zero (dark.textPrimary == AppColors.white e
// dark.textSecondary == AppColors.textGray, byte a byte).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/inicio_tab.dart';

final _s = AppStrings(AppLanguage.ptBr);

Future<void> _pumpInicioTab(WidgetTester tester, ThemeData theme) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const Scaffold(body: InicioTab(isActive: true)),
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

  testWidgets('InicioTab renderiza em Light sem exceção', (tester) async {
    await _pumpInicioTab(tester, AppTheme.light);
    expect(tester.takeException(), isNull);
    expect(find.byType(InicioTab), findsOneWidget);
  });

  testWidgets('InicioTab continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await _pumpInicioTab(tester, AppTheme.dark);
    expect(tester.takeException(), isNull);
    expect(find.byType(InicioTab), findsOneWidget);
  });

  testWidgets('título usa textPrimary do tema em Light', (tester) async {
    await _pumpInicioTab(tester, AppTheme.light);
    expect(_colorOf(tester, _s.homeTitle), ApexThemeColors.light.textPrimary);
  });

  testWidgets('subtítulo usa textSecondary do tema em Light', (tester) async {
    await _pumpInicioTab(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.homeSubtitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    await _pumpInicioTab(tester, AppTheme.dark);
    expect(_colorOf(tester, _s.homeTitle), AppColors.white);
  });

  testWidgets(
    'subtítulo permanece AppColors.textGray em Dark (regressão zero)',
    (tester) async {
      await _pumpInicioTab(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.homeSubtitle), AppColors.textGray);
    },
  );

  testWidgets(
    'empty hint usa textSecondary com alpha reforçado (0.85) em Light',
    (tester) async {
      // 0.6 (mesmo alpha do Dark) rendia só ~2.81:1 sobre o fundo claro —
      // abaixo do mínimo de 3:1 para texto grande. Light usa 0.85 (~4.92:1).
      await _pumpInicioTab(tester, AppTheme.light);
      final color = _colorOf(tester, _s.homeEmptyHint);
      expect(
        color,
        ApexThemeColors.light.textSecondary.withValues(alpha: 0.85),
      );
    },
  );

  testWidgets(
    'empty hint permanece com alpha 0.6 em Dark (regressão zero)',
    (tester) async {
      await _pumpInicioTab(tester, AppTheme.dark);
      final color = _colorOf(tester, _s.homeEmptyHint);
      expect(color, AppColors.textGray.withValues(alpha: 0.6));
    },
  );
}
