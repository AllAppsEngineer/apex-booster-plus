// APEX-FEEDBACK-U4E-PREMIUM Task 4 — migração do Light theme na
// GfxProfileScreen. Header, banner do jogo, cartões de perfil (Equilibrado/
// Desempenho/Qualidade/Economia/Nenhum) e o disclaimer honesto (CLAUDE.md
// §10) usavam AppColors.white/textGray fixos (pensados para o Dark). Estes
// testes fixam o uso dos tokens ApexThemeColors em Light e pinam os valores
// Dark como regressão zero. O texto do disclaimer permanece byte-a-byte
// idêntico em ambos os temas — apenas o token de cor muda.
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
import 'package:apex_booster_plus/domain/entities/gfx_profile.dart';
import 'package:apex_booster_plus/presentation/screens/gfx_profile/gfx_profile_screen.dart';

const _appsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/apps');

const _gameId = 'g1';

final _s = AppStrings(AppLanguage.ptBr);

final _game = ApexGame(
  id: _gameId,
  name: 'Test Game',
  packageName: 'com.test.game',
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

final _gameWithProfile = _game.copyWith(
  localProfileName: GfxProfile.performance.label,
);

Future<void> _primeLibrary(ApexGame game) async {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode([game.toJson()]),
  });
}

void _installMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_appsChannel, (call) async => null);
}

Future<void> _pumpGfxProfile(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const GfxProfileScreen(gameId: _gameId),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, null);
  });

  group('sem perfil selecionado', () {
    setUp(() => _primeLibrary(_game));

    testWidgets('GfxProfileScreen renderiza em Light sem exceção', (
      tester,
    ) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.byType(GfxProfileScreen), findsOneWidget);
    });

    testWidgets('GfxProfileScreen continua renderizando em Dark sem exceção', (
      tester,
    ) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.byType(GfxProfileScreen), findsOneWidget);
    });

    testWidgets('título do header usa textPrimary do tema em Light', (
      tester,
    ) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(_colorOf(tester, _s.gfxTitle), ApexThemeColors.light.textPrimary);
    });

    testWidgets(
        'título do header permanece AppColors.white em Dark (regressão zero)',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.gfxTitle), AppColors.white);
    });

    testWidgets('nome do jogo (banner) usa textPrimary do tema em Light', (
      tester,
    ) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(_colorOf(tester, 'Test Game'), ApexThemeColors.light.textPrimary);
    });

    testWidgets(
        'nome do jogo (banner) permanece AppColors.white em Dark (regressão zero)',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      expect(_colorOf(tester, 'Test Game'), AppColors.white);
    });

    testWidgets(
        // CLAUDE.md §10 — disclaimer honesto: texto igual em ambos os temas,
        // só o token de cor muda.
        'disclaimer (footnote) usa textSecondary do tema em Light, texto inalterado',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(find.text(_s.gfxFootnote), findsOneWidget);
      expect(
        _colorOf(tester, _s.gfxFootnote),
        ApexThemeColors.light.textSecondary,
      );
    });

    testWidgets(
        'disclaimer (footnote) mantém o texto e permanece com alpha 0.5 do textGray em Dark (regressão zero)',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      expect(find.text(_s.gfxFootnote), findsOneWidget);
      expect(
        _colorOf(tester, _s.gfxFootnote),
        AppColors.textGray.withValues(alpha: 0.5),
      );
    });

    testWidgets(
        // Sem perfil salvo, o card "Nenhum" é o selecionado (isSelected:
        // true), então seu rótulo usa textPrimary — mesmo token do rótulo
        // "selecionado" dos demais cards de perfil.
        'card "Nenhum" (selecionado por ausência de perfil) usa textPrimary do tema em Light',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.gfxNoneLabel),
        ApexThemeColors.light.textPrimary,
      );
    });
  });

  group('com perfil Desempenho selecionado', () {
    setUp(() => _primeLibrary(_gameWithProfile));

    testWidgets('GfxProfileScreen renderiza card selecionado em Light sem exceção',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.text(_s.gfxProfileLabel(GfxProfile.performance)), findsWidgets);
    });

    testWidgets('GfxProfileScreen renderiza card selecionado em Dark sem exceção',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.text(_s.gfxProfileLabel(GfxProfile.performance)), findsWidgets);
    });

    testWidgets(
        // Desempenho -> apexGreen; card selecionado usa greenOnContainerLight
        // como foreground (ícone check + rótulo) em Light.
        'ícone de check do card selecionado (Desempenho/apexGreen) usa greenOnContainerLight em Light',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.light);
      final checkIcon = tester.widget<Icon>(
        find.byIcon(Icons.check_circle_rounded).first,
      );
      expect(checkIcon.color, ApexThemeColors.light.greenOnContainerLight);
    });

    testWidgets(
        'ícone de check do card selecionado (Desempenho/apexGreen) permanece apexGreen em Dark (regressão zero)',
        (tester) async {
      await _pumpGfxProfile(tester, AppTheme.dark);
      final checkIcon = tester.widget<Icon>(
        find.byIcon(Icons.check_circle_rounded).first,
      );
      expect(checkIcon.color, AppColors.apexGreen);
    });
  });
}
