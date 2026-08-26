// APEX-FEEDBACK-U4E1 — correção de contraste do Light Theme na PrepararTab
// (o caso mais crítico do relatório físico no Vaio TL10). Título, subtítulo,
// empty state e o Snapshot do dispositivo usavam AppColors.white/textGray
// fixos — quase invisíveis sobre o fundo Light. O CTA desabilitado usava
// verde a 20% de alpha (quase invisível em Light). Estes testes fixam o uso
// dos tokens ApexThemeColors em Light e pinam os valores Dark como
// regressão zero.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/preparar_tab.dart';

final _s = AppStrings(AppLanguage.ptBr);

final _game = ApexGame(
  id: 'g1',
  name: 'Test Game',
  packageName: 'com.test.game',
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

void _primeEmptyLibrary() {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode(<Map<String, dynamic>>[]),
  });
}

void _primeLibraryWithGame() {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode([_game.toJson()]),
  });
}

void _installMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/metrics'),
        (call) async {
          if (call.method == 'getMemoryInfo') {
            return {
              'availableBytes': 2048 * 1024 * 1024,
              'totalBytes': 8192 * 1024 * 1024,
              'lowMemory': false,
              'thresholdBytes': 500000000,
            };
          }
          return null;
        },
      );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/focus_mode'),
        (call) async {
          if (call.method == 'isPermissionGranted') return false;
          return null;
        },
      );
}

void _clearMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/metrics'),
        null,
      );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/focus_mode'),
        null,
      );
}

Future<void> _pumpPrepararTab(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const Scaffold(body: PrepararTab(isActive: true)),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1000));
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
    _installMockChannels();
  });
  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
    _clearMockChannels();
  });

  group('biblioteca vazia', () {
    setUp(_primeEmptyLibrary);

    testWidgets('PrepararTab renderiza em Light sem exceção', (tester) async {
      await _pumpPrepararTab(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.byType(PrepararTab), findsOneWidget);
    });

    testWidgets('PrepararTab continua renderizando em Dark sem exceção', (
      tester,
    ) async {
      await _pumpPrepararTab(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.byType(PrepararTab), findsOneWidget);
    });

    testWidgets('título usa textPrimary do tema em Light', (tester) async {
      await _pumpPrepararTab(tester, AppTheme.light);
      expect(_colorOf(tester, _s.prepTitle), ApexThemeColors.light.textPrimary);
    });

    testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
      tester,
    ) async {
      await _pumpPrepararTab(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.prepTitle), AppColors.white);
    });

    testWidgets('empty state usa token Light adequado', (tester) async {
      await _pumpPrepararTab(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.prepEmptyTitle),
        ApexThemeColors.light.textPrimary,
      );
      expect(
        _colorOf(tester, _s.prepEmptyDesc),
        ApexThemeColors.light.textSecondary,
      );
    });

    testWidgets('CTA desabilitado usa colors.divider/disabled em Light', (
      tester,
    ) async {
      await _pumpPrepararTab(tester, AppTheme.light);
      final button = tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byKey(const Key('prepararCTAButton')),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.onPressed, isNull);
      final style = button.style!;
      final disabledBg = style.backgroundColor!.resolve({WidgetState.disabled});
      final disabledFg = style.foregroundColor!.resolve({WidgetState.disabled});
      expect(disabledBg, ApexThemeColors.light.divider);
      expect(disabledFg, ApexThemeColors.light.disabled);
      // Distinguível do texto normal (textSecondary), não apenas visível.
      expect(disabledFg, isNot(equals(ApexThemeColors.light.textSecondary)));
    });

    testWidgets(
      'CTA desabilitado em Dark preserva verde translúcido/textGray (regressão zero)',
      (tester) async {
        await _pumpPrepararTab(tester, AppTheme.dark);
        final button = tester.widget<ElevatedButton>(
          find.descendant(
            of: find.byKey(const Key('prepararCTAButton')),
            matching: find.byType(ElevatedButton),
          ),
        );
        final style = button.style!;
        final disabledBg = style.backgroundColor!.resolve({
          WidgetState.disabled,
        });
        final disabledFg = style.foregroundColor!.resolve({
          WidgetState.disabled,
        });
        expect(disabledBg, AppColors.apexGreen.withValues(alpha: 0.2));
        expect(disabledFg, AppColors.textGray);
      },
    );
  });

  group('com jogo selecionado — Snapshot do dispositivo', () {
    setUp(_primeLibraryWithGame);

    testWidgets('labels do Snapshot usam textPrimary do tema em Light', (
      tester,
    ) async {
      await _pumpPrepararTab(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.snapshotRamAvail),
        ApexThemeColors.light.textPrimary.withValues(alpha: 0.82),
      );
    });

    testWidgets(
      'card do Snapshot usa cardSurface sólido em Light (não gradiente)',
      (tester) async {
        await _pumpPrepararTab(tester, AppTheme.light);
        final container = tester.widget<Container>(
          find
              .ancestor(
                of: find.text(_s.snapshotRamAvail),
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
      'card do Snapshot Dark continua com gradiente translúcido (regressão zero)',
      (tester) async {
        await _pumpPrepararTab(tester, AppTheme.dark);
        final container = tester.widget<Container>(
          find
              .ancestor(
                of: find.text(_s.snapshotRamAvail),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.gradient, isNotNull);
        expect(decoration.color, isNull);
      },
    );
  });
}
