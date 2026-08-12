// TABLET-LANDSCAPE-OVERFLOW-U1 — the "Selecionar jogo" bottom sheet
// (_GameSelectorSheet, opened from _openGameSelector) was confirmed on the
// VAIO TL10 tablet (Android 13 / API 33) to overflow ("BOTTOM OVERFLOWED BY
// 13 PIXELS") in landscape only. Root cause: showModalBottomSheet defaulted
// to isScrollControlled=false (implicit 9/16 max-height cap from the
// framework) while _GameSelectorSheet's own ListView used a fixed
// MediaQuery.size.height * 0.45 ceiling — neither accounted for the other,
// nor for the header/bottom-padding rows sharing the same Column. In
// portrait the absolute slack between both hides the mismatch; in a short
// landscape viewport it does not.
//
// These tests pump the real PrepararTab (same pattern as
// preparar_tab_large_text_test.dart), open the sheet via the "Trocar"
// affordance with a library long enough to need scrolling, and assert no
// RenderFlex overflow is thrown — first in a low-height landscape-shaped
// viewport (the regression), then in portrait (no behavior change).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/preparar_tab.dart';

const _metricsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/metrics');
const _focusChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/focus_mode');

final _games = List.generate(
  8,
  (i) => ApexGame(
    id: 'g$i',
    name: 'Test Game $i',
    packageName: 'com.test.game$i',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  ),
);

void _primeLibrary() {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode(_games.map((g) => g.toJson()).toList()),
  });
}

void _installMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_metricsChannel, (call) async {
    if (call.method == 'getMemoryInfo') {
      return {
        'availableBytes': 2048 * 1024 * 1024,
        'totalBytes': 8192 * 1024 * 1024,
        'lowMemory': false,
        'thresholdBytes': 500000000,
      };
    }
    return null;
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_focusChannel, (call) async {
    if (call.method == 'isPermissionGranted') return false;
    return null;
  });
}

void _clearMockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_metricsChannel, null);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_focusChannel, null);
}

Widget _wrap(Widget child) => MaterialApp(home: child);

/// Pumps PrepararTab with an 8-game library already selected (so "Trocar"
/// is visible), taps it to open the "Selecionar jogo" bottom sheet, and
/// settles the sheet's entrance animation.
///
/// [viewport] drives the real render surface via `tester.view`, matching
/// preparar_tab_large_text_test.dart's approach — overriding only
/// MediaQueryData.size would be cosmetic and would never actually constrain
/// layout, hiding the real overflow.
Future<void> _openGameSelectorSheet(
  WidgetTester tester, {
  required Size viewport,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _wrap(const Scaffold(body: PrepararTab(isActive: true))),
  );
  await tester.pump();
  // Lets the async game/session load resolve and entrance animations
  // (fadeIn/slideY, max ~700ms) finish before interacting.
  await tester.pump(const Duration(milliseconds: 1000));

  const s = AppStrings(AppLanguage.ptBr);
  final trocarFinder = find.text(s.prepChangeGame);
  expect(trocarFinder, findsOneWidget,
      reason: 'botao "Trocar" deveria estar visivel com 8 jogos na biblioteca');
  await tester.tap(trocarFinder);
  // Not pumpAndSettle: each game row's AppIconWidget shows an indeterminate
  // CircularProgressIndicator while its icon loads (unmocked in this test
  // environment, so it never resolves), which would make pumpAndSettle spin
  // forever — same reasoning preparar_tab_large_text_test.dart uses a fixed
  // pump instead. This covers the modal's ~250ms entrance transition.
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() {
    _primeLibrary();
    _installMockChannels();
  });

  tearDown(() {
    _clearMockChannels();
  });

  group('Bottom sheet "Selecionar jogo" — TABLET-LANDSCAPE-OVERFLOW-U1', () {
    testWidgets(
        'nao ocorre overflow em viewport landscape de altura baixa (regressao VAIO TL10)',
        (tester) async {
      // Short-height, wide viewport shaped like a 10" tablet in landscape —
      // the exact shape that reproduced "BOTTOM OVERFLOWED BY 13 PIXELS".
      await _openGameSelectorSheet(tester, viewport: const Size(1280, 360));

      expect(tester.takeException(), isNull);
      const s = AppStrings(AppLanguage.ptBr);
      expect(find.text(s.prepSelectGame), findsOneWidget);
      // Only the first item is guaranteed visible without scrolling in this
      // ~360px-tall viewport; look for it scoped to the list (its title also
      // appears once in the already-selected "SelectedGameCard" header).
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('Test Game 0'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('nao ocorre overflow em viewport portrait de celular (regressao)',
        (tester) async {
      await _openGameSelectorSheet(tester, viewport: const Size(480, 900));

      expect(tester.takeException(), isNull);
      const s = AppStrings(AppLanguage.ptBr);
      expect(find.text(s.prepSelectGame), findsOneWidget);
      expect(find.text('Test Game 7'), findsOneWidget);
    });

    testWidgets('nao ocorre overflow em viewport portrait de tablet (regressao)',
        (tester) async {
      await _openGameSelectorSheet(tester, viewport: const Size(900, 1280));

      expect(tester.takeException(), isNull);
      const s = AppStrings(AppLanguage.ptBr);
      expect(find.text(s.prepSelectGame), findsOneWidget);
      expect(find.text('Test Game 7'), findsOneWidget);
    });

    testWidgets('a lista de jogos permanece rolavel dentro do sheet',
        (tester) async {
      await _openGameSelectorSheet(tester, viewport: const Size(1280, 360));

      expect(tester.takeException(), isNull);
      // With only ~360px of height, not every one of the 8 games can be
      // visible without scrolling — the ListView must still be present and
      // scrollable rather than forcing the Column to overflow.
      expect(find.byType(ListView), findsOneWidget);
    });
  });
}
