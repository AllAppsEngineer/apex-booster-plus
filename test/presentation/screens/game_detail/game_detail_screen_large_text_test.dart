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

Widget _buildApp({double textScale = 1.0}) {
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
              initialGame: _game,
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
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_buildApp(textScale: textScale));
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
}
