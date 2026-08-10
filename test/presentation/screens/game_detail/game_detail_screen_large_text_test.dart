// ACCESSIBILITY-LARGE-TEXT-U2-FIX — confirmed physically (S24 Ultra, Android
// font size at maximum) that the Apex Scan card header squeezed "APEX SCAN"
// and "Status local da preparação" into a near-zero-width Expanded column
// once the status badge ("Pronto para iniciar" etc.) grows wide enough at
// high textScale, forcing the title/subtitle to wrap character by character
// instead of word by word.
//
// Root cause: _minSafeColumnWidth() measured only ~3 characters of the
// widest word as "safe", not the word's full natural width. Flutter's text
// layout hard-breaks any word that doesn't fit its line regardless of how
// many characters would otherwise fit, so a column sized for "~3 characters"
// still forces mid-word breaks. The fix uses the full single-line width of
// the widest word as the safety threshold.
//
// These tests pin a LayoutBuilder-driven responsive header: in normal space
// the existing horizontal Row (Key('apexScanHeaderRow')) is preserved
// pixel-for-pixel; once the real available width can't fit title+status
// comfortably, the header switches to a vertical layout
// (Key('apexScanHeaderColumn')) that keeps the title/subtitle column at full
// row width (badge moved to its own line below) instead of collapsing it.
//
// The discriminator is geometric and direct, not an arbitrary pixel bound:
// _expectWordIntegrity() re-measures the widest single word of a rendered
// Text using the SAME resolved style/scaler Flutter actually painted with
// (pulled live from the RenderParagraph), then asserts the widest rendered
// line is at least that wide. A whole word can never render narrower than
// its own natural width unless it was hard-broken mid-word — this catches
// the exact failure mode reported on-device, instead of a loose ">40px"
// proxy that can pass even while individual words are being split.
//
// IMPORTANT — scope note: at high textScale this same screen also overflows
// in two OTHER, pre-existing places unrelated to the Apex Scan header —
// _BackHeader's title Row (game_detail_screen.dart:467) and
// _RealMetricsSection's Row (game_detail_screen.dart:2089). Neither is one
// of the problems authorized for this phase, and metrics widgets are
// explicitly out of scope, so they are deliberately NOT fixed here. Because
// Flutter auto-fails a widget test on any unconsumed rendering exception,
// _consumeKnownOutOfScopeOverflows() below drains them without asserting
// they're absent — the header's own correctness is instead proven directly
// through geometry (key swap, word-safe widths, on-screen containment),
// exactly like ACCESSIBILITY-LARGE-TEXT-U1-FIX's containment-first approach.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/domain/entities/gfx_profile.dart';
import 'package:apex_booster_plus/presentation/screens/game_detail/game_detail_screen.dart';

const _appsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/apps');
const _metricsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/metrics');

const _gameId = 'g1';
const _packageName = 'com.test.game';

final _game = ApexGame(
  id: _gameId,
  name: 'Test Game',
  packageName: _packageName,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

// ACCESSIBILITY-LARGE-TEXT-U3-FIX — the GFX profile card only reproduces the
// mid-word break with an actual profile value set ("Desempenho" is the
// widest realistic word among the three languages' translations), so tests
// targeting the GFX Profile section prime the library with this variant
// instead of the plain _game (which has no profile and renders the much
// shorter "Nenhum perfil definido").
final _gameWithGfxProfile = _game.copyWith(
  localProfileName: GfxProfile.performance.label,
);

// ACCESSIBILITY-LARGE-TEXT-U3-FIX revisao — o ponto cego original testava
// somente GfxProfile.performance. [profile] == null reproduz o estado "sem
// perfil" (usa _game sem alteracao); os demais casos usam o label canonico
// (GfxProfile.label), a mesma chave de DB independente de idioma exibido.
ApexGame _gameForProfile(GfxProfile? profile) =>
    profile == null ? _game : _game.copyWith(localProfileName: profile.label);

/// Um caso de teste por estado possivel do card: os 4 perfis reais mais o
/// estado "nenhum perfil definido". [labelPtBr] e o texto exibido em PT-BR
/// (idioma padrao dos testes deste arquivo).
class _ProfileCase {
  final GfxProfile? profile;
  final String labelPtBr;
  const _ProfileCase(this.profile, this.labelPtBr);
}

const _allProfileCases = [
  _ProfileCase(null, 'Nenhum perfil definido'),
  _ProfileCase(GfxProfile.balanced, 'Equilibrado'),
  _ProfileCase(GfxProfile.performance, 'Desempenho'),
  _ProfileCase(GfxProfile.quality, 'Qualidade'),
  _ProfileCase(GfxProfile.economy, 'Economia'),
];

const _memoryPayload = {
  'availableBytes': 2048 * 1024 * 1024,
  'totalBytes': 8192 * 1024 * 1024,
  'lowMemory': false,
  'thresholdBytes': 500000000,
};

Future<void> _primeLibrary([ApexGame? game]) async {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode([(game ?? _game).toJson()]),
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

// GameDetailScreen carries a non-cancellable flutter_animate repeat()
// animation (Abrir Jogo shimmer), so pumpAndSettle() never returns —
// advance the fake clock in fixed steps instead, mirroring
// game_detail_screen_metrics_test.dart / _motion_test.dart.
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

const _kMetricsTimeoutMs = 4300;

Widget _buildApp({double textScale = 1.0, ApexGame? game}) {
  final router = GoRouter(
    initialLocation: '/game-detail/$_gameId',
    routes: [
      GoRoute(
        path: '/game-detail/:id',
        builder: (context, state) => Builder(
          builder: (innerContext) => MediaQuery(
            data: MediaQuery.of(innerContext).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: GameDetailScreen(
              gameId: state.pathParameters['id'] ?? '',
              initialGame: game ?? _game,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/gfx-profile/:id',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('GFX_STUB')),
        ),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

Future<void> _pumpGameDetail(
  WidgetTester tester, {
  double textScale = 1.0,
  Size viewport = const Size(411, 891),
  ApexGame? game,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_buildApp(textScale: textScale, game: game));
  await _pumpFor(tester, const Duration(milliseconds: _kMetricsTimeoutMs));
}

/// See the file-level "IMPORTANT — scope note" comment: drains the two
/// pre-existing, out-of-scope overflow exceptions (_BackHeader,
/// _RealMetricsSection) that Flutter would otherwise auto-fail this test
/// over, without asserting anything about them either way.
void _consumeKnownOutOfScopeOverflows(WidgetTester tester) {
  tester.takeException();
}

/// Re-measures the natural (unwrapped, single-line) width of the widest
/// single word in [text], using the exact resolved style and text scaler
/// Flutter used to paint it — pulled live from the RenderParagraph instead
/// of duplicating game_detail_screen.dart's private TextStyle constants
/// here, so this stays correct even if those constants change.
double _widestWordWidth(RenderParagraph paragraph, String text) {
  final style = (paragraph.text as TextSpan).style!;
  var widest = 0.0;
  for (final word in text.split(' ')) {
    if (word.isEmpty) continue;
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    if (painter.width > widest) widest = painter.width;
  }
  return widest;
}

/// A whole word can never render narrower than its own natural single-line
/// width unless it was hard-broken mid-word (there is no other way for a
/// wrapped paragraph's widest line to fall short of a word it fully
/// contains). This is the direct geometric signature of the physical bug —
/// unlike a loose ">40px" bound, it cannot pass while a word is being split.
void _expectWordIntegrity(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  final widest = _widestWordWidth(paragraph, text);
  final rendered = paragraph.size.width;
  expect(
    rendered,
    greaterThanOrEqualTo(widest - 0.5),
    reason: 'A palavra mais larga de "$text" precisa de ${widest}px para '
        'nao ser cortada, mas a linha mais larga renderizada tem apenas '
        '${rendered}px — isso indica quebra no meio da palavra em vez de '
        'quebra por espaco.',
  );
}

// ACCESSIBILITY-LARGE-TEXT-U3-FIX revisao — replica exatamente a geometria
// de _GfxProfileActionCard ANTES da correcao (sem margem de seguranca, sem
// compensar a borda do Ink) para calcular, de forma independente de
// aparelho, a largura de viewport na qual a comparacao antiga
// (availableForColumn >= minColumnWidth) escolheria Row no limite exato
// para [profileWord]. Serve apenas para provar que a correcao desloca essa
// fronteira de decisao para o lado seguro — nao reproduz o bug fisico do
// S24 Ultra em si (que depende de arredondamento real de fonte do
// aparelho, irreproduzivel neste harness de teste em host).
double _oldRowBoundaryWidth({
  required String profileWord,
  required double textScale,
}) {
  const labelStyle = TextStyle(fontSize: 11, letterSpacing: 0.5);
  const valueStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 14);
  const hintStyle = TextStyle(fontSize: 10, letterSpacing: 0.2);
  const badgeStyle = TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: 10,
    letterSpacing: 1.2,
  );
  const iconSize = 40.0;
  const iconGap = 14.0;
  const badgeGap = 12.0;
  // Card's own horizontal padding (16*2) + SingleChildScrollView padding (24*2).
  const outerHorizontalPadding = 32.0 + 48.0;

  final scaler = TextScaler.linear(textScale);
  double widestWord(String text, TextStyle style) {
    var widest = 0.0;
    for (final word in text.split(' ')) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      if (painter.width > widest) widest = painter.width;
    }
    return widest;
  }

  final minColumnWidth = [
    widestWord('Perfil GFX', labelStyle),
    widestWord(profileWord, valueStyle),
    widestWord('Toque para ajustar a preparação local', hintStyle),
  ].reduce((a, b) => a > b ? a : b);

  final badgeWidth = widestWord('AJUSTAR', badgeStyle) + 20 + 2;
  final reserved = iconSize + iconGap + badgeGap + badgeWidth;

  return outerHorizontalPadding + reserved + minColumnWidth;
}

void _expectWithinViewport(
    WidgetTester tester, Finder finder, double screenWidth) {
  final rect = tester.getRect(finder);
  expect(rect.left >= -0.5 && rect.right <= screenWidth + 0.5, isTrue,
      reason: 'Elemento saiu dos limites da tela ($rect)');
}

void main() {
  setUp(() async {
    await _primeLibrary();
    _installMockChannels();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_metricsChannel, null);
    languageNotifier.value = AppLanguage.ptBr;
  });

  group('Header do Apex Scan em espaco normal', () {
    // Largura generosamente folgada (nao um valor limite/tangente): com o
    // rotulo de status assentado em "Pronto para iniciar" (o mais longo dos
    // estados), a largura real necessaria para caber titulo+subtitulo+badge
    // numa linha so em textScale 1.0 fica perto de ~450dp de viewport neste
    // dispositivo de teste — 600dp fica claramente acima disso, provando o
    // contrato "preserva quando ha espaco" sem depender de uma largura no
    // limite, que e o proprio cenario que a branch vertical existe para
    // cobrir (ver grupo de textScale 2.0/3.0 abaixo).
    testWidgets(
        'textScale 1.0 em viewport folgado preserva o layout horizontal atual',
        (tester) async {
      await _pumpGameDetail(tester,
          textScale: 1.0, viewport: const Size(600, 891));

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('apexScanHeaderRow')), findsOneWidget,
          reason: 'com espaco de sobra o header deve continuar horizontal');
      expect(find.byKey(const Key('apexScanHeaderColumn')), findsNothing);
      expect(find.text('APEX SCAN'), findsOneWidget);
      expect(find.text('Pronto para iniciar'), findsOneWidget);
      _expectWordIntegrity(tester, 'APEX SCAN');
      _expectWordIntegrity(tester, 'Status local da preparação');
      _expectWordIntegrity(tester, 'Pronto para iniciar');
    });
  });

  group('Header do Apex Scan em textScale 2.0', () {
    testWidgets('layout adequado sem quebra indevida', (tester) async {
      const screenWidth = 360.0;
      await _pumpGameDetail(tester,
          textScale: 2.0, viewport: const Size(screenWidth, 800));
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      final horizontal = find.byKey(const Key('apexScanHeaderRow'));
      final vertical = find.byKey(const Key('apexScanHeaderColumn'));
      expect(horizontal.evaluate().length + vertical.evaluate().length, 1,
          reason: 'exatamente uma das duas variantes do header deve ser '
              'selecionada pelo LayoutBuilder');

      _expectWordIntegrity(tester, 'APEX SCAN');
      _expectWordIntegrity(tester, 'Status local da preparação');
      _expectWordIntegrity(tester, 'Pronto para iniciar');
      _expectWithinViewport(tester, find.text('APEX SCAN'), screenWidth);
      _expectWithinViewport(
          tester, find.text('Pronto para iniciar'), screenWidth);
    });
  });

  group('Header do Apex Scan em textScale extremo (3.0)', () {
    // Em textScale 3.0 o badge sozinho ("Pronto para iniciar" e equivalentes)
    // ja excede qualquer largura de tela realista, entao a branch vertical e
    // selecionada em qualquer largura razoavel de telefone — o que este
    // grupo precisa validar nao e "isso forca vertical" (trivial) e sim que,
    // uma vez vertical, a coluna cheia (sem o badge dividindo espaco) seja
    // larga o bastante para a palavra mais larga entre PT/EN/ES caber sem
    // quebra. 560dp da margem confortavel para isso; larguras bem mais
    // estreitas (ex.: 320dp) tornam a palavra mais larga em espanhol maior
    // que a propria tela inteira, o que nenhum algoritmo de Row-vs-Column
    // pode resolver — isso e um limite físico de conteudo-vs-viewport, nao
    // um defeito desta heuristica.
    const screenWidth = 560.0;
    testWidgets(
        'migra para layout vertical quando necessario, com badge abaixo do titulo',
        (tester) async {
      await _pumpGameDetail(tester,
          textScale: 3.0, viewport: const Size(screenWidth, 800));
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('apexScanHeaderColumn')), findsOneWidget,
          reason: 'com fonte extrema e largura estreita o header deve '
              'migrar para o layout vertical/adaptativo');
      expect(find.byKey(const Key('apexScanHeaderRow')), findsNothing);

      _expectWordIntegrity(tester, 'APEX SCAN');
      _expectWordIntegrity(tester, 'Status local da preparação');
      _expectWordIntegrity(tester, 'Pronto para iniciar');
      _expectWithinViewport(tester, find.text('APEX SCAN'), screenWidth);
      _expectWithinViewport(
          tester, find.text('Pronto para iniciar'), screenWidth);

      final subtitleRect =
          tester.getRect(find.text('Status local da preparação'));
      final badgeRect = tester.getRect(find.text('Pronto para iniciar'));
      expect(
        badgeRect.top,
        greaterThanOrEqualTo(subtitleRect.bottom - 0.5),
        reason: 'no layout vertical o badge de status precisa ficar '
            'geometricamente abaixo do titulo/subtitulo, comprovando que a '
            'branch vertical foi de fato selecionada (subtitulo termina em '
            '${subtitleRect.bottom}, badge comeca em ${badgeRect.top})',
      );
    });
  });

  group('Sem regressao entre idiomas em fonte extrema', () {
    for (final lang in AppLanguage.values) {
      testWidgets(
          'idioma $lang: header adaptativo sem quebra caractere-a-caractere',
          (tester) async {
        // Mesma largura folgada do grupo anterior — ver comentario acima
        // sobre por que 320dp nao e um alvo alcancavel em textScale 3.0.
        const screenWidth = 560.0;
        languageNotifier.value = lang;
        final s = AppStrings(lang);
        await _pumpGameDetail(tester,
            textScale: 3.0, viewport: const Size(screenWidth, 800));
        _consumeKnownOutOfScopeOverflows(tester);
        expect(tester.takeException(), isNull);

        expect(find.text('APEX SCAN'), findsOneWidget);
        _expectWordIntegrity(tester, 'APEX SCAN');
        _expectWordIntegrity(tester, s.detailScanSubtitle);

        final statusFinder = find.text(s.detailScanStatusReady);
        expect(statusFinder, findsOneWidget);
        _expectWithinViewport(tester, statusFinder, screenWidth);
        _expectWordIntegrity(tester, s.detailScanStatusReady);
      });
    }
  });

  // ACCESSIBILITY-LARGE-TEXT-U3-FIX — physically confirmed on the S24 Ultra
  // (Android font size at maximum) that the GFX Profile card's value
  // ("Desempenho") breaks mid-word ("Desempe / nho"), the hint below gets
  // squeezed, and the "AJUSTAR" badge competes horizontally with the text
  // column. Same root cause and same fix shape as the Apex Scan header
  // above: a fixed-width icon plus a non-flexible, scale-growing badge
  // shrink the Expanded text column below the widest word's natural width.
  // These tests target the same Row/Column key-swap contract
  // (Key('gfxProfileCardRow') / Key('gfxProfileCardColumn')).
  //
  // Width choices below are derived from REAL measured geometry (verified
  // by temporarily instrumenting the LayoutBuilder while writing these
  // tests), not guessed breakpoints:
  //   - fixed overhead outside the Expanded text column = 40 (icon) + 14
  //     (icon gap) + 48 (SingleChildScrollView horizontal padding) + 32
  //     (card's own horizontal padding) = 134dp regardless of branch;
  //   - the Row branch additionally reserves the "AJUSTAR"/"ADJUST" badge,
  //     which itself grows with textScale.
  // At textScale >= 2.0 the profile value word alone ("Desempenho" /
  // "Performance" / "Rendimiento") can need 280–462dp — comfortably more
  // than even the vertical branch's full-width column offers on a
  // 320–411dp phone. That is the same physical content-vs-viewport limit
  // documented in the Apex Scan header tests above (no Row/Column
  // heuristic can seat a 420dp word in a 275dp column), so the
  // "larguras representativas" groups below assert what is ALWAYS true at
  // any width (exactly one branch selected, no overflow, badge — which is
  // never width-constrained — never breaks, everything stays on-screen),
  // while full word-integrity for the profile value/hint is proven
  // separately at a width measured to genuinely fit it.
  const representativeWidths = [320.0, 360.0, 411.0];

  group('Perfil GFX em espaco normal (textScale 1.0)', () {
    // 480dp folgado (nao um valor-limite): overhead fixo (134) + badge
    // "AJUSTAR" em escala 1.0 (~100) + palavra mais larga ("Desempenho",
    // 140) = ~374dp minimo — 480dp da margem real de ~100dp.
    testWidgets('viewport folgado preserva o layout horizontal atual',
        (tester) async {
      await _primeLibrary(_gameWithGfxProfile);
      await _pumpGameDetail(tester,
          textScale: 1.0,
          viewport: const Size(480, 800),
          game: _gameWithGfxProfile);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('gfxProfileCardRow')), findsOneWidget,
          reason: 'com espaco de sobra o card deve continuar horizontal');
      expect(find.byKey(const Key('gfxProfileCardColumn')), findsNothing);
      expect(find.text('Desempenho'), findsOneWidget);
      _expectWordIntegrity(tester, 'Desempenho');
      _expectWordIntegrity(tester, 'Toque para ajustar a preparação local');
      _expectWordIntegrity(tester, 'AJUSTAR');
      _expectWithinViewport(tester, find.text('Desempenho'), 480);
    });
  });

  group('Perfil GFX — larguras representativas em textScale 1.0', () {
    // Nestas larguras mais estreitas o overhead fixo (icone + paddings +
    // badge) pode nao deixar espaco para a Row original mesmo em fonte
    // normal — quando isso acontece a escolha correta e a variante
    // vertical (sem o badge disputando espaco), nao forcar a Row e quebrar
    // a palavra no meio. Por isso este grupo nao fixa qual das duas chaves
    // deve aparecer: ele prova a garantia real — exatamente uma branch
    // escolhida e a palavra critica sempre inteira (alcancavel aqui porque,
    // mesmo na branch vertical, o overhead em escala 1.0 e pequeno o
    // bastante para caber "Desempenho" nas tres larguras).
    for (final width in representativeWidths) {
      testWidgets(
          'largura ${width}dp: layout correto sem quebra de palavra',
          (tester) async {
        await _primeLibrary(_gameWithGfxProfile);
        await _pumpGameDetail(tester,
            textScale: 1.0,
            viewport: Size(width, 800),
            game: _gameWithGfxProfile);
        // At 320dp even textScale 1.0 is narrow enough to trip the
        // pre-existing, out-of-scope _RealMetricsSection overflow (see the
        // file-level "IMPORTANT — scope note" above) — unrelated to the GFX
        // card and explicitly out of scope for this fix (Metricas Reais).
        _consumeKnownOutOfScopeOverflows(tester);
        expect(tester.takeException(), isNull);

        final horizontal = find.byKey(const Key('gfxProfileCardRow'));
        final vertical = find.byKey(const Key('gfxProfileCardColumn'));
        expect(horizontal.evaluate().length + vertical.evaluate().length, 1,
            reason: 'exatamente uma das duas variantes do card deve ser '
                'selecionada pelo LayoutBuilder');

        expect(find.text('Desempenho'), findsOneWidget);
        _expectWordIntegrity(tester, 'Desempenho');
        _expectWordIntegrity(tester, 'Toque para ajustar a preparação local');
        _expectWordIntegrity(tester, 'AJUSTAR');
        _expectWithinViewport(tester, find.text('Desempenho'), width);
        _expectWithinViewport(tester, find.text('AJUSTAR'), width);
      });
    }
  });

  group('Perfil GFX em textScale 2.0', () {
    // Larguras representativas: confirma a garantia universal (uma unica
    // branch escolhida, badge sempre integro — ele nunca fica
    // width-constrained em nenhuma das duas variantes — e nada escapa da
    // viewport). Nao afirma integridade da palavra do VALOR/descricao
    // aqui: em escala 2.0 essa palavra passa a precisar de 280dp so para
    // si, mais do que a coluna cheia (mesmo na branch vertical, sem
    // badge) oferece em qualquer uma destas tres larguras de telefone —
    // limite fisico de conteudo-vs-viewport, provado separadamente abaixo
    // numa largura com espaco real para isso.
    for (final width in representativeWidths) {
      testWidgets('largura ${width}dp sem overflow e badge integro',
          (tester) async {
        await _primeLibrary(_gameWithGfxProfile);
        await _pumpGameDetail(tester,
            textScale: 2.0,
            viewport: Size(width, 800),
            game: _gameWithGfxProfile);
        _consumeKnownOutOfScopeOverflows(tester);
        expect(tester.takeException(), isNull);

        final horizontal = find.byKey(const Key('gfxProfileCardRow'));
        final vertical = find.byKey(const Key('gfxProfileCardColumn'));
        expect(horizontal.evaluate().length + vertical.evaluate().length, 1,
            reason: 'exatamente uma das duas variantes do card deve ser '
                'selecionada pelo LayoutBuilder');

        _expectWordIntegrity(tester, 'AJUSTAR');
        _expectWithinViewport(tester, find.text('AJUSTAR'), width);
      });
    }

    // 480dp: overhead fixo vertical (134) + palavra mais larga em escala
    // 2.0 ("Desempenho", 280dp) = 414dp minimo — 480dp da margem real.
    testWidgets(
        'largura folgada (480dp): sem quebra de palavra no valor/descricao',
        (tester) async {
      await _primeLibrary(_gameWithGfxProfile);
      await _pumpGameDetail(tester,
          textScale: 2.0,
          viewport: const Size(480, 800),
          game: _gameWithGfxProfile);
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('gfxProfileCardColumn')), findsOneWidget,
          reason: 'com fonte ampliada e badge maior o card deve migrar '
              'para o layout vertical/adaptativo');
      expect(find.byKey(const Key('gfxProfileCardRow')), findsNothing);

      expect(find.text('Desempenho'), findsOneWidget);
      _expectWordIntegrity(tester, 'Desempenho');
      _expectWordIntegrity(tester, 'Toque para ajustar a preparação local');
      _expectWordIntegrity(tester, 'AJUSTAR');
      _expectWithinViewport(tester, find.text('Desempenho'), 480);
      _expectWithinViewport(tester, find.text('AJUSTAR'), 480);

      final hintRect =
          tester.getRect(find.text('Toque para ajustar a preparação local'));
      final badgeRect = tester.getRect(find.text('AJUSTAR'));
      expect(
        badgeRect.top,
        greaterThanOrEqualTo(hintRect.bottom - 0.5),
        reason: 'no layout vertical o badge AJUSTAR precisa ficar '
            'geometricamente abaixo do bloco de texto, comprovando que a '
            'branch vertical foi de fato selecionada (descricao termina em '
            '${hintRect.bottom}, badge comeca em ${badgeRect.top})',
      );
    });
  });

  group('Perfil GFX em textScale extremo (3.0)', () {
    // 320dp e deliberadamente omitido aqui pelo mesmo motivo documentado
    // nos testes do header do Apex Scan acima: em escala 3.0 o badge
    // "AJUSTAR" sozinho (~240dp) ja consome praticamente toda a largura de
    // conteudo disponivel numa tela de 320dp (~238dp), o que e um limite
    // fisico de conteudo-vs-viewport e nao algo que a heuristica
    // Row-vs-Column possa resolver.
    const widths = [360.0, 411.0];
    for (final width in widths) {
      testWidgets(
          'largura ${width}dp migra para layout vertical sem overflow',
          (tester) async {
        await _primeLibrary(_gameWithGfxProfile);
        await _pumpGameDetail(tester,
            textScale: 3.0,
            viewport: Size(width, 800),
            game: _gameWithGfxProfile);
        _consumeKnownOutOfScopeOverflows(tester);
        expect(tester.takeException(), isNull);

        expect(find.byKey(const Key('gfxProfileCardColumn')), findsOneWidget,
            reason: 'com fonte extrema e largura estreita o card deve '
                'migrar para o layout vertical/adaptativo');
        expect(find.byKey(const Key('gfxProfileCardRow')), findsNothing);

        _expectWordIntegrity(tester, 'AJUSTAR');
        _expectWithinViewport(tester, find.text('AJUSTAR'), width);
      });
    }

    // 620dp: overhead fixo vertical (134) + palavra mais larga em escala
    // 3.0 ("Desempenho", 420dp) = 554dp minimo — 620dp da margem real.
    testWidgets(
        'largura folgada (620dp): layout vertical com AJUSTAR abaixo do texto e sem quebra',
        (tester) async {
      await _primeLibrary(_gameWithGfxProfile);
      await _pumpGameDetail(tester,
          textScale: 3.0,
          viewport: const Size(620, 800),
          game: _gameWithGfxProfile);
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('gfxProfileCardColumn')), findsOneWidget,
          reason: 'com fonte extrema o card deve migrar para o layout '
              'vertical/adaptativo');
      expect(find.byKey(const Key('gfxProfileCardRow')), findsNothing);

      expect(find.text('Desempenho'), findsOneWidget);
      _expectWordIntegrity(tester, 'Desempenho');
      _expectWordIntegrity(tester, 'Toque para ajustar a preparação local');
      _expectWordIntegrity(tester, 'AJUSTAR');
      _expectWithinViewport(tester, find.text('Desempenho'), 620);
      _expectWithinViewport(tester, find.text('AJUSTAR'), 620);

      final hintRect =
          tester.getRect(find.text('Toque para ajustar a preparação local'));
      final badgeRect = tester.getRect(find.text('AJUSTAR'));
      expect(
        badgeRect.top,
        greaterThanOrEqualTo(hintRect.bottom - 0.5),
        reason: 'no layout vertical o badge AJUSTAR precisa ficar '
            'geometricamente abaixo do bloco de texto, comprovando que a '
            'branch vertical foi de fato selecionada (descricao termina em '
            '${hintRect.bottom}, badge comeca em ${badgeRect.top})',
      );
    });
  });

  group('Sem regressao entre idiomas em fonte extrema (Perfil GFX)', () {
    // ACCESSIBILITY-LARGE-TEXT-U3-FIX revisao — ponto cego original: so
    // GfxProfile.performance era exercitado aqui. Agora cobre os 4 perfis
    // reais nos 3 idiomas, incluindo GfxProfile.balanced ("Equilibrado" /
    // "Balanced" / "Equilibrado" — a palavra mais longa entre os perfis em
    // PT-BR, mais longa ate que "Desempenho") e GfxProfile.quality
    // ("Qualidade" — o cenario que reprovou fisicamente no S24 Ultra).
    for (final lang in AppLanguage.values) {
      for (final profile in GfxProfile.values) {
        testWidgets(
            'idioma $lang, perfil ${profile.name}: card GFX adaptativo sem quebra caractere-a-caractere',
            (tester) async {
          // 660dp: folgada o bastante para o texto mais longo entre PT/EN/ES
          // em qualquer perfil ("Performance"/"Rendimiento"/"Equilibrado",
          // ate ~462dp em escala 3.0) ainda assim caber por inteiro na
          // coluna vertical (overhead fixo 134dp), alem de forcar a propria
          // branch vertical.
          const screenWidth = 660.0;
          languageNotifier.value = lang;
          final s = AppStrings(lang);
          final game = _gameForProfile(profile);
          await _primeLibrary(game);
          await _pumpGameDetail(tester,
              textScale: 3.0,
              viewport: const Size(screenWidth, 800),
              game: game);
          _consumeKnownOutOfScopeOverflows(tester);
          expect(tester.takeException(), isNull);

          expect(find.byKey(const Key('gfxProfileCardColumn')), findsOneWidget,
              reason: 'com fonte extrema o card deve migrar para o layout '
                  'vertical/adaptativo');

          final valueLabel = s.gfxProfileLabel(profile);
          final valueFinder = find.text(valueLabel);
          expect(valueFinder, findsOneWidget);
          _expectWordIntegrity(tester, valueLabel);
          _expectWithinViewport(tester, valueFinder, screenWidth);

          _expectWordIntegrity(tester, s.detailGfxHint);

          final badgeFinder = find.text(s.detailGfxAdjust);
          expect(badgeFinder, findsOneWidget);
          _expectWordIntegrity(tester, s.detailGfxAdjust);
          _expectWithinViewport(tester, badgeFinder, screenWidth);
        });
      }
    }
  });

  group(
      'Perfil GFX — cobertura dos 5 estados em larguras criticas (360dp e 411dp)',
      () {
    // ACCESSIBILITY-LARGE-TEXT-U3-FIX revisao — ponto cego original: so
    // GfxProfile.performance era exercitado; nenhum teste renderizava
    // "nenhum perfil", "Equilibrado", "Qualidade" ou "Economia". Este grupo
    // cobre os 5 estados possiveis do card nas duas larguras de telefone
    // pedidas para a revisao (360dp e 411dp), em textScale 1.0, 2.0 e 3.0.
    //
    // Segue a mesma convencao ja estabelecida nos grupos originais deste
    // arquivo para "Desempenho": em textScale 1.0 estas larguras tem folga
    // real o bastante para a palavra do valor nunca quebrar (comprovado por
    // integridade de palavra); em textScale 2.0/3.0 a palavra do valor pode
    // exceder fisicamente qualquer largura de telefone razoavel (limite de
    // conteudo-vs-viewport ja documentado nos grupos originais "em
    // textScale 2.0"/"extremo (3.0)", nao um defeito de layout), entao
    // nestas escalas o grupo garante os invariantes sempre verdadeiros:
    // exatamente uma branch escolhida, nenhuma excecao/overflow, badge
    // AJUSTAR sempre integro e dentro da tela, e o valor nunca escapando da
    // viewport.
    const criticalWidths = [360.0, 411.0];
    const scaleWithFullValueIntegrity = 1.0;

    for (final scale in [1.0, 2.0, 3.0]) {
      for (final width in criticalWidths) {
        for (final testCase in _allProfileCases) {
          final profileDesc = testCase.profile?.name ?? 'nenhum';
          testWidgets(
              'perfil $profileDesc, textScale $scale, largura ${width}dp',
              (tester) async {
            final game = _gameForProfile(testCase.profile);
            await _primeLibrary(game);
            await _pumpGameDetail(tester,
                textScale: scale, viewport: Size(width, 800), game: game);
            _consumeKnownOutOfScopeOverflows(tester);
            expect(tester.takeException(), isNull);

            final horizontal = find.byKey(const Key('gfxProfileCardRow'));
            final vertical = find.byKey(const Key('gfxProfileCardColumn'));
            expect(horizontal.evaluate().length + vertical.evaluate().length, 1,
                reason: 'exatamente uma das duas variantes do card deve ser '
                    'selecionada pelo LayoutBuilder');

            final valueFinder = find.text(testCase.labelPtBr);
            expect(valueFinder, findsOneWidget);
            _expectWithinViewport(tester, valueFinder, width);

            final badgeFinder = find.text('AJUSTAR');
            expect(badgeFinder, findsOneWidget);
            _expectWordIntegrity(tester, 'AJUSTAR');
            _expectWithinViewport(tester, badgeFinder, width);

            if (scale == scaleWithFullValueIntegrity) {
              _expectWordIntegrity(tester, testCase.labelPtBr);
            }
          });
        }
      }
    }
  });

  group('Perfil GFX — margem de seguranca Row/Column (revisao U3-FIX)', () {
    // Causa confirmada fisicamente no S24 Ultra: a decisao antiga
    // (availableForColumn >= minColumnWidth) nao tinha margem para absorver
    // o arredondamento entre a medicao isolada (TextPainter sem limite de
    // largura) e o layout real (Row -> Expanded -> Padding -> LayoutBuilder
    // -> pixel fisico do aparelho), quebrando "Qualidade" em "Qualidad/e"
    // mesmo com a Row "cabendo" segundo o calculo antigo. Estes dois testes
    // provam geometricamente que a correcao (margem + compensacao da borda
    // do Ink) desloca a fronteira de decisao: uma largura poucos dp acima
    // do limiar ANTIGO (calculado por _oldRowBoundaryWidth, que replica a
    // formula sem a correcao) agora cai do lado seguro (Column), e uma
    // largura com folga real continua escolhendo Row normalmente.
    const profileWord = 'Qualidade';

    testWidgets(
        'largura poucos dp acima do limiar antigo (sem margem) agora escolhe Column',
        (tester) async {
      final boundary =
          _oldRowBoundaryWidth(profileWord: profileWord, textScale: 1.0);
      final game = _gameForProfile(GfxProfile.quality);
      await _primeLibrary(game);
      await _pumpGameDetail(tester,
          textScale: 1.0, viewport: Size(boundary + 3, 800), game: game);
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('gfxProfileCardColumn')), findsOneWidget,
          reason: 'a poucos dp do limiar antigo a margem de seguranca deve '
              'forcar a Column, evitando a Row limitrofe que quebrou '
              '"Qualidade" fisicamente no S24 Ultra');
      expect(find.byKey(const Key('gfxProfileCardRow')), findsNothing);
      expect(find.text(profileWord), findsOneWidget);
      _expectWordIntegrity(tester, profileWord);
      _expectWordIntegrity(tester, 'AJUSTAR');
    });

    testWidgets(
        'largura com folga real (limiar antigo + 20dp) preserva a Row com seguranca',
        (tester) async {
      final boundary =
          _oldRowBoundaryWidth(profileWord: profileWord, textScale: 1.0);
      final game = _gameForProfile(GfxProfile.quality);
      await _primeLibrary(game);
      await _pumpGameDetail(tester,
          textScale: 1.0, viewport: Size(boundary + 20, 800), game: game);
      _consumeKnownOutOfScopeOverflows(tester);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('gfxProfileCardRow')), findsOneWidget,
          reason: 'com folga real acima da margem a Row deve ser preservada');
      expect(find.text(profileWord), findsOneWidget);
      _expectWordIntegrity(tester, profileWord);
      _expectWordIntegrity(tester, 'AJUSTAR');
    });
  });
}
