// APEX-FEEDBACK-U4E-PREMIUM Task 2 — migração do Light theme na HistoricoTab.
// Título, subtítulo e empty state usavam AppColors.white/textGray fixos
// (pensados para o Dark). Estes testes fixam o uso dos tokens
// ApexThemeColors em Light e pinam os valores Dark como regressão zero.
//
// O empty-state (ícone/título/desc) foi deliberadamente mantido discreto em
// Light — título usa colors.textSecondary (não textPrimary) para não
// competir visualmente com o nome do jogo nos cards reais quando a lista for
// populada. Em Dark, o título permanece AppColors.white byte a byte
// (regressão zero) via `isDark ? colors.textPrimary : colors.textSecondary`.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/domain/entities/session_record.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/historico_tab.dart';

final _s = AppStrings(AppLanguage.ptBr);

final _session = SessionRecord(
  id: 's1',
  gameId: 'g1',
  gameName: 'Test Game',
  packageName: 'com.test.game',
  launchedAt: DateTime(2026, 1, 1, 10, 30),
  launchStatus: 'success',
  focusModeAvailable: false,
  focusModeAttempted: false,
  metricsAvailable: false,
);

void _primeEmptyHistory() {
  SharedPreferences.setMockInitialValues({});
}

void _primeHistoryWithSession() {
  SharedPreferences.setMockInitialValues({
    'apex_sessions': jsonEncode([_session.toJson()]),
  });
}

Future<void> _pumpHistoricoTab(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const Scaffold(body: HistoricoTab(isActive: true)),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() => languageNotifier.value = AppLanguage.ptBr);
  tearDown(() => languageNotifier.value = AppLanguage.ptBr);

  group('lista vazia', () {
    setUp(_primeEmptyHistory);

    testWidgets('HistoricoTab renderiza em Light sem exceção', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.byType(HistoricoTab), findsOneWidget);
    });

    testWidgets('HistoricoTab continua renderizando em Dark sem exceção', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.byType(HistoricoTab), findsOneWidget);
    });

    testWidgets('título usa textPrimary do tema em Light', (tester) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.historyTitle),
        ApexThemeColors.light.textPrimary,
      );
    });

    testWidgets('subtítulo usa textSecondary do tema em Light', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.historySubtitle),
        ApexThemeColors.light.textSecondary,
      );
    });

    testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.historyTitle), AppColors.white);
    });

    testWidgets(
      'subtítulo permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
        await _pumpHistoricoTab(tester, AppTheme.dark);
        expect(_colorOf(tester, _s.historySubtitle), AppColors.textGray);
      },
    );

    testWidgets(
      'empty-state título usa textSecondary (discreto) em Light',
      (tester) async {
        await _pumpHistoricoTab(tester, AppTheme.light);
        expect(
          _colorOf(tester, _s.historyEmptyTitle),
          ApexThemeColors.light.textSecondary,
        );
      },
    );

    testWidgets('empty-state desc usa textSecondary em Light', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.historyEmptyDesc),
        ApexThemeColors.light.textSecondary,
      );
    });

    testWidgets(
      'empty-state título permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
        await _pumpHistoricoTab(tester, AppTheme.dark);
        expect(_colorOf(tester, _s.historyEmptyTitle), AppColors.white);
      },
    );

    testWidgets(
      'empty-state desc permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
        await _pumpHistoricoTab(tester, AppTheme.dark);
        expect(_colorOf(tester, _s.historyEmptyDesc), AppColors.textGray);
      },
    );
  });

  group('com sessão registrada', () {
    setUp(_primeHistoryWithSession);

    testWidgets('HistoricoTab renderiza card de sessão em Light sem exceção', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.text('Test Game'), findsOneWidget);
    });

    testWidgets('HistoricoTab renderiza card de sessão em Dark sem exceção', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.text('Test Game'), findsOneWidget);
    });

    testWidgets('nome do jogo usa textPrimary do tema em Light', (
      tester,
    ) async {
      await _pumpHistoricoTab(tester, AppTheme.light);
      expect(_colorOf(tester, 'Test Game'), ApexThemeColors.light.textPrimary);
    });

    testWidgets(
      'nome do jogo permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
        await _pumpHistoricoTab(tester, AppTheme.dark);
        expect(_colorOf(tester, 'Test Game'), AppColors.white);
      },
    );
  });
}
