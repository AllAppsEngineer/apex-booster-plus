// ACCESSIBILITY-LARGE-TEXT-U2-FIX — "ESCOLHER APP INSTALADO" was confirmed
// physically (S24 Ultra, Android font size at maximum) to be cut/wrapped
// because the button sits in a SizedBox with a fixed height (48),
// incompatible with the 2-line text extreme textScale demands. These tests
// pin the button to grow vertically (minHeight, not a fixed height) instead
// of clipping the label.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/biblioteca_tab.dart';

void _primeEmptyLibrary() {
  SharedPreferences.setMockInitialValues({
    'apex_game_library': jsonEncode(<Map<String, dynamic>>[]),
  });
}

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child,
      ),
    ),
  );
}

Future<void> _pumpBibliotecaTab(
  WidgetTester tester, {
  double textScale = 1.0,
  Size viewport = const Size(411, 891),
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _wrap(const Scaffold(body: BibliotecaTab(isActive: true)), textScale: textScale),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  setUp(() {
    _primeEmptyLibrary();
  });

  group('Botao "ESCOLHER APP INSTALADO" cresce com fonte extrema', () {
    testWidgets('textScale 1.0 mantem a altura atual do botao (regressao)',
        (tester) async {
      await _pumpBibliotecaTab(tester, textScale: 1.0);

      expect(tester.takeException(), isNull);
      final buttonRect =
          tester.getRect(find.byKey(const Key('appPickerButton')));
      expect(buttonRect.height, closeTo(48, 6));
    });

    testWidgets(
        'textScale 2.0: o texto do botao fica inteiramente contido dentro do botao',
        (tester) async {
      await _pumpBibliotecaTab(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      final buttonRect =
          tester.getRect(find.byKey(const Key('appPickerButton')));
      final textRect = tester.getRect(find.text('ESCOLHER APP INSTALADO'));
      expect(
        textRect.height <= buttonRect.height + 0.5,
        isTrue,
        reason:
            'o texto "ESCOLHER APP INSTALADO" (altura ${textRect.height}) '
            'nao cabe dentro do botao (altura ${buttonRect.height}) — o '
            'botao precisa crescer verticalmente em vez de cortar o texto',
      );
    });

    testWidgets('textScale 2.0: botao cresce alem da altura fixa original',
        (tester) async {
      await _pumpBibliotecaTab(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      final buttonRect =
          tester.getRect(find.byKey(const Key('appPickerButton')));
      expect(buttonRect.height, greaterThan(48),
          reason: 'com fonte extrema o botao deve crescer alem dos 48px '
              'originais para acomodar o texto em 2 linhas');
    });

    testWidgets('texto do botao permanece centralizado', (tester) async {
      await _pumpBibliotecaTab(tester, textScale: 2.0);

      final textWidget =
          tester.widget<Text>(find.text('ESCOLHER APP INSTALADO'));
      expect(textWidget.textAlign, TextAlign.center);
    });
  });
}
