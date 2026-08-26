// APEX-FEEDBACK-U4E-PREMIUM Task 4 — migração do Light theme no
// PreparationPanel (seção PREPARAÇÃO APEX / placebo, CLAUDE.md §9.2). Título
// e rótulos neutros dos chips/badges usavam AppColors.textGray/white fixos
// (pensados para o Dark); os ícones dos módulos usavam as cores de marca
// (apexGreen/energyOrange) diretamente, o que falha o contraste em Light.
// Estes testes fixam os novos tokens em Light e pinam os valores Dark como
// regressão zero.
//
// Também cobre a exigência do CLAUDE.md §9.2: a cor usada por esta seção
// placebo (o tom derivado greenOnContainerLight/orangeOnContainerLight, uma
// cor de marca saturada) deve permanecer distinta dos tokens neutros
// textPrimary/textSecondary que a seção irmã MÉTRICAS REAIS usa para seus
// rótulos/valores reais (game_detail_screen.dart's _RealMetricsSection) —
// verificado aqui por identidade de token, já que as duas seções vivem em
// arquivos/widgets diferentes e não podem ser montadas como uma única árvore
// a partir deste arquivo isolado do widget.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/game_detail/preparation_panel.dart';

final _s = AppStrings(AppLanguage.ptBr);

const _kEntranceSettleMs = 3500;

Future<void> _pumpFor(
  WidgetTester tester,
  Duration total, {
  Duration step = const Duration(milliseconds: 100),
}) async {
  var remaining = total;
  while (remaining > Duration.zero) {
    final thisStep = remaining < step ? remaining : step;
    await tester.pump(thisStep);
    remaining -= thisStep;
  }
}

Widget _wrap(ThemeData theme) {
  return MaterialApp(
    theme: theme,
    home: const Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: PreparationPanel(),
        ),
      ),
    ),
  );
}

Future<void> _pumpIdle(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(_wrap(theme));
  // flutter_animate's idle-button pulse schedules its playback via a real
  // Timer even with delay: Duration.zero — a bare pump() never advances the
  // fake clock, tripping flutter_test's `!timersPending` invariant at
  // teardown. A pump with a non-zero duration flushes it.
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpPreparing(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(_wrap(theme));
  await tester.pump();
  await tester.tap(find.byKey(preparationPanelPrepareButtonKey));
  await tester.pump();
  await _pumpFor(tester, const Duration(milliseconds: _kEntranceSettleMs));
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() => languageNotifier.value = AppLanguage.ptBr);
  tearDown(() => languageNotifier.value = AppLanguage.ptBr);

  group('idle', () {
    testWidgets('PreparationPanel renderiza em Light sem exceção', (
      tester,
    ) async {
      await _pumpIdle(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.byType(PreparationPanel), findsOneWidget);
    });

    testWidgets('PreparationPanel continua renderizando em Dark sem exceção', (
      tester,
    ) async {
      await _pumpIdle(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.byType(PreparationPanel), findsOneWidget);
    });

    testWidgets('título da seção usa textSecondary do tema em Light', (
      tester,
    ) async {
      await _pumpIdle(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.detailModulesTitle),
        ApexThemeColors.light.textSecondary,
      );
    });

    testWidgets(
        'título da seção permanece AppColors.textGray em Dark (regressão zero)',
        (tester) async {
      await _pumpIdle(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.detailModulesTitle), AppColors.textGray);
    });
  });

  group('preparing/ready — chips e badges', () {
    testWidgets(
        'PreparationPanel renderiza sequência completa em Light sem exceção',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      expect(tester.takeException(), isNull);
      expect(find.text(_s.detailModuleFps), findsOneWidget);
    });

    testWidgets(
        'PreparationPanel renderiza sequência completa em Dark sem exceção',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.text(_s.detailModuleFps), findsOneWidget);
    });

    testWidgets(
        'ícone do chip FPS (apexGreen) usa greenOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final icon = tester.widget<Icon>(find.byIcon(Icons.speed_rounded));
      expect(icon.color, ApexThemeColors.light.greenOnContainerLight);
    });

    testWidgets(
        'ícone do chip FPS (apexGreen) permanece AppColors.apexGreen em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      final icon = tester.widget<Icon>(find.byIcon(Icons.speed_rounded));
      expect(icon.color, AppColors.apexGreen);
    });

    testWidgets(
        'ícone do chip GPU (energyOrange) usa orangeOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final icon =
          tester.widget<Icon>(find.byIcon(Icons.videogame_asset_rounded));
      expect(icon.color, ApexThemeColors.light.orangeOnContainerLight);
    });

    testWidgets(
        'ícone do chip GPU (energyOrange) permanece AppColors.energyOrange em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      final icon =
          tester.widget<Icon>(find.byIcon(Icons.videogame_asset_rounded));
      expect(icon.color, AppColors.energyOrange);
    });

    testWidgets(
        'rótulo neutro do chip FPS usa textPrimary do tema em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.detailModuleFps),
        ApexThemeColors.light.textPrimary,
      );
    });

    testWidgets(
        'rótulo neutro do chip FPS permanece AppColors.white em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.detailModuleFps), AppColors.white);
    });

    // CLAUDE.md §9.2 — a cor de marca do placebo (greenOnContainerLight)
    // deve permanecer distinta dos tokens neutros textPrimary/textSecondary
    // que a seção irmã MÉTRICAS REAIS usa para seus rótulos/valores.
    testWidgets(
        'cor de marca do placebo (greenOnContainerLight) é distinta dos tokens neutros usados por MÉTRICAS REAIS em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final icon = tester.widget<Icon>(find.byIcon(Icons.speed_rounded));
      expect(icon.color, isNotNull);
      expect(
        icon.color,
        isNot(equals(ApexThemeColors.light.textPrimary)),
        reason: 'PREPARAÇÃO APEX icon color must not collide with the '
            'neutral textPrimary token MÉTRICAS REAIS uses for its values.',
      );
      expect(
        icon.color,
        isNot(equals(ApexThemeColors.light.textSecondary)),
        reason: 'PREPARAÇÃO APEX icon color must not collide with the '
            'neutral textSecondary token MÉTRICAS REAIS uses for its labels.',
      );
    });
  });

  // TASK-6B-NEON-CONTRAST-CLOSURE — closes the Task 6 report's residual
  // finding for neonCyan/neonViolet/neonLime/neonMagenta. Only neonCyan and
  // neonLime/neonMagenta failed their applicable WCAG bar as actually used
  // here (fresh WCAG computation, not assumed) and got a Light-only derived
  // on-container token; neonViolet already clears its 3:1 icon bar
  // unmodified (3.91:1 vs white) and intentionally received no token.
  group('preparing/ready — neon chip/badge contrast closure (Task 6B)', () {
    testWidgets(
        'ícone do chip Ping (neonCyan) usa neonCyanOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final icon = tester.widget<Icon>(find.byIcon(Icons.wifi_rounded));
      expect(icon.color, ApexThemeColors.light.neonCyanOnContainerLight);
    });

    testWidgets(
        'ícone do chip Ping (neonCyan) permanece AppColors.neonCyan em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      final icon = tester.widget<Icon>(find.byIcon(Icons.wifi_rounded));
      expect(icon.color, AppColors.neonCyan);
    });

    testWidgets(
        'ícone do chip Otimização (neonViolet) permanece AppColors.neonViolet em Light '
        '(já limpa a barra de 3:1 sem token derivado)', (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final icon = tester.widget<Icon>(find.byIcon(Icons.tune_rounded));
      expect(icon.color, AppColors.neonViolet);
    });

    testWidgets(
        'ícone do chip Otimização (neonViolet) permanece AppColors.neonViolet em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      final icon = tester.widget<Icon>(find.byIcon(Icons.tune_rounded));
      expect(icon.color, AppColors.neonViolet);
    });

    testWidgets(
        'rótulo do badge Boost aplicado (neonLime) usa neonLimeOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.detailModuleBoostApplied),
        ApexThemeColors.light.neonLimeOnContainerLight,
      );
    });

    testWidgets(
        'rótulo do badge Boost aplicado (neonLime) permanece AppColors.neonLime em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      expect(_colorOf(tester, _s.detailModuleBoostApplied), AppColors.neonLime);
    });

    testWidgets(
        'ícone do badge Boost aplicado (neonLime) usa neonLimeOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final row = find
          .ancestor(
            of: find.text(_s.detailModuleBoostApplied),
            matching: find.byType(Row),
          )
          .first;
      final icon = tester.widget<Icon>(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
      );
      expect(icon.color, ApexThemeColors.light.neonLimeOnContainerLight);
    });

    testWidgets(
        'rótulo do badge Performance melhorada (neonMagenta) usa neonMagentaOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      expect(
        _colorOf(tester, _s.detailModulePerfImproved),
        ApexThemeColors.light.neonMagentaOnContainerLight,
      );
    });

    testWidgets(
        'rótulo do badge Performance melhorada (neonMagenta) permanece AppColors.neonMagenta em Dark (regressão zero)',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.dark);
      expect(
        _colorOf(tester, _s.detailModulePerfImproved),
        AppColors.neonMagenta,
      );
    });

    testWidgets(
        'ícone do badge Performance melhorada (neonMagenta) usa neonMagentaOnContainerLight em Light',
        (tester) async {
      await _pumpPreparing(tester, AppTheme.light);
      final row = find
          .ancestor(
            of: find.text(_s.detailModulePerfImproved),
            matching: find.byType(Row),
          )
          .first;
      final icon = tester.widget<Icon>(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
      );
      expect(icon.color, ApexThemeColors.light.neonMagentaOnContainerLight);
    });
  });
}
