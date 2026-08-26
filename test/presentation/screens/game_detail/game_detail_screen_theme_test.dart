// APEX-FEEDBACK-U4E-PREMIUM Task 4 — migração do Light theme na
// GameDetailScreen. Header, banner do jogo, cartão GFX Profile, Apex Scan
// card e MÉTRICAS REAIS/PREPARAÇÃO APEX usavam AppColors.white/textGray
// fixos (pensados para o Dark). Estes testes fixam o uso dos tokens
// ApexThemeColors em Light e pinam os valores Dark como regressão zero.
//
// Também cobre a exigência do CLAUDE.md §9.2: a seção MÉTRICAS REAIS deve
// permanecer visualmente distinguível da seção PREPARAÇÃO APEX/placebo em
// Light — aqui verificado ao vivo (não apenas por identidade de token)
// comparando a cor real de um chip do placebo com a cor real de um valor de
// métrica real, após abrir o painel de preparação.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/presentation/screens/game_detail/game_detail_screen.dart';
import 'package:apex_booster_plus/presentation/widgets/game_detail/preparation_panel.dart';

const _appsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/apps');
const _metricsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/metrics');

const _gameId = 'g1';
const _packageName = 'com.test.game';

final _s = AppStrings(AppLanguage.ptBr);

final _game = ApexGame(
  id: _gameId,
  name: 'Test Game',
  packageName: _packageName,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

const _memoryPayload = {
  'availableBytes': 2048 * 1024 * 1024,
  'totalBytes': 8192 * 1024 * 1024,
  'lowMemory': false,
  'thresholdBytes': 500000000,
};

Future<void> _primeLibrary() async {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode([_game.toJson()]),
  });
}

void _installMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_appsChannel, (call) async {
    switch (call.method) {
      case 'getInstalledApps':
        return [
          {
            'appName': 'Test Game',
            'packageName': _packageName,
            'isGame': true,
          },
        ];
      default:
        return null;
    }
  });

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_metricsChannel, (call) async {
    if (call.method == 'getMemoryInfo') return _memoryPayload;
    return null;
  });
}

// GameDetailScreen carries non-cancellable flutter_animate/repeat()
// animations (Launch button shimmer, PreparationPanel's ambient scanner),
// so pumpAndSettle() never returns. Advance the fake clock in fixed steps
// instead, matching the pattern in game_detail_screen_metrics_test.dart.
Future<void> _pumpFor(
  WidgetTester tester,
  Duration total, {
  Duration step = const Duration(milliseconds: 50),
}) async {
  var remaining = total;
  while (remaining > Duration.zero) {
    final thisStep = remaining < step ? remaining : step;
    await tester.pump(thisStep);
    remaining -= thisStep;
  }
}

Widget _buildApp(ThemeData theme) {
  final router = GoRouter(
    initialLocation: '/game-detail/$_gameId',
    routes: [
      GoRoute(
        path: '/game-detail/:id',
        builder: (context, state) => GameDetailScreen(
          gameId: state.pathParameters['id'] ?? '',
          initialGame: _game,
        ),
      ),
    ],
  );
  return MaterialApp.router(theme: theme, routerConfig: router);
}

Future<void> _pumpGameDetail(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(_buildApp(theme));
  await _pumpFor(tester, const Duration(milliseconds: 4300));
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() async {
    languageNotifier.value = AppLanguage.ptBr;
    await _primeLibrary();
    _installMockChannels();
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_metricsChannel, null);
  });

  testWidgets('GameDetailScreen renderiza em Light sem exceção', (
    tester,
  ) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(tester.takeException(), isNull);
    expect(find.byType(GameDetailScreen), findsOneWidget);
  });

  testWidgets('GameDetailScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    await _pumpGameDetail(tester, AppTheme.dark);
    expect(tester.takeException(), isNull);
    expect(find.byType(GameDetailScreen), findsOneWidget);
  });

  testWidgets('título do header usa textPrimary do tema em Light', (
    tester,
  ) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(_colorOf(tester, _s.detailTitle), ApexThemeColors.light.textPrimary);
  });

  testWidgets('título do header permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.dark);
    expect(_colorOf(tester, _s.detailTitle), AppColors.white);
  });

  testWidgets('nome do jogo usa textPrimary do tema em Light', (
    tester,
  ) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(_colorOf(tester, 'Test Game'), ApexThemeColors.light.textPrimary);
  });

  testWidgets('nome do jogo permanece AppColors.white em Dark (regressão zero)',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.dark);
    expect(_colorOf(tester, 'Test Game'), AppColors.white);
  });

  testWidgets(
      'label do GFX Profile card usa textSecondary do tema em Light',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.detailGfxProfileLabel),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'label do GFX Profile card permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.dark);
    expect(_colorOf(tester, _s.detailGfxProfileLabel), AppColors.textGray);
  });

  testWidgets(
      'título MÉTRICAS REAIS usa textSecondary do tema em Light',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.detailMetricsTitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'título MÉTRICAS REAIS permanece AppColors.textGray em Dark (regressão zero)',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.dark);
    expect(_colorOf(tester, _s.detailMetricsTitle), AppColors.textGray);
  });

  testWidgets(
      'título PREPARAÇÃO APEX (módulos) usa textSecondary do tema em Light',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(
      _colorOf(tester, _s.detailModulesTitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'valor de RAM disponível (MÉTRICAS REAIS) usa textPrimary do tema em Light',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.light);
    expect(_colorOf(tester, '2048 MB'), ApexThemeColors.light.textPrimary);
  });

  // CLAUDE.md §9.2 — separação visual obrigatória entre MÉTRICAS REAIS e
  // PREPARAÇÃO APEX/placebo. Abre o painel de preparação (idle -> preparing)
  // e compara, ao vivo, a cor de um chip placebo (FPS, apexGreen ->
  // greenOnContainerLight em Light) com a cor de um valor de métrica real
  // (RAM disponível, textPrimary em Light) — devem ser tokens diferentes.
  testWidgets(
      'cor do chip placebo (PREPARAÇÃO APEX) difere da cor do valor real (MÉTRICAS REAIS) em Light',
      (tester) async {
    await _pumpGameDetail(tester, AppTheme.light);

    await tester.ensureVisible(find.byKey(preparationPanelPrepareButtonKey));
    await tester.pump();
    await tester.tap(find.byKey(preparationPanelPrepareButtonKey));
    // _sequenceCompleteMs for normal motion: base 300 + 6*410 + tail 570.
    await _pumpFor(tester, const Duration(milliseconds: 3500));

    // FPS chip's icon renders the placebo accent hue directly (apexGreen ->
    // greenOnContainerLight in Light); the chip's own label text is neutral
    // (textPrimary) by design, matching the _Badge/_ConfirmBadge precedent.
    final fpsChipIcon =
        tester.widget<Icon>(find.byIcon(Icons.speed_rounded));
    final ramValueText = tester.widget<Text>(find.text('2048 MB'));

    expect(fpsChipIcon.color, isNotNull);
    expect(ramValueText.style?.color, isNotNull);
    expect(
      fpsChipIcon.color,
      isNot(equals(ramValueText.style!.color)),
      reason:
          'PREPARAÇÃO APEX (placebo) chip color must stay visually distinct '
          'from the MÉTRICAS REAIS real-value color token in Light, per '
          'CLAUDE.md §9.2.',
    );
    expect(fpsChipIcon.color, ApexThemeColors.light.greenOnContainerLight);
    expect(ramValueText.style!.color, ApexThemeColors.light.textPrimary);
  });
}
