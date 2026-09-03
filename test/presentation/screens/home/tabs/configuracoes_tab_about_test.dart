import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/configuracoes_tab.dart';

Widget _wrapConfig() => MaterialApp(
      home: Scaffold(body: ConfiguracoesTab()),
    );

void _mockFocusChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel(
        'com.allappsengineer.apex_booster_plus/focus_mode'),
    (call) async {
      if (call.method == 'isPermissionGranted') return false;
      return null;
    },
  );
}

void _clearFocusChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel(
        'com.allappsengineer.apex_booster_plus/focus_mode'),
    null,
  );
}

const _appsChannel =
    MethodChannel('com.allappsengineer.apex_booster_plus/apps');
final List<MethodCall> _appsChannelCalls = [];

void _mockAppsChannel() {
  _appsChannelCalls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_appsChannel, (call) async {
    _appsChannelCalls.add(call);
    return null;
  });
}

void _clearAppsChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_appsChannel, null);
}

const _overlayChannel = MethodChannel('apex/overlay');

void _mockOverlayChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_overlayChannel, (call) async {
    switch (call.method) {
      case 'isOverlayPermissionGranted': return false;
      case 'isFloatingShowing': return false;
      case 'hideFloating': return null;
      case 'openOverlayPermissionSettings': return null;
      default: return null;
    }
  });
}

void _clearOverlayChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_overlayChannel, null);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _mockFocusChannel();
    _mockAppsChannel();
    _mockOverlayChannel();
  });

  tearDown(() {
    _clearFocusChannel();
    _clearAppsChannel();
    _clearOverlayChannel();
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('card Sobre renderiza sem crash', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('card Sobre exibe nome Apex Booster+', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Apex Booster+'), findsOneWidget);
  });

  testWidgets(
      'card Sobre exibe o versionName real recebido do canal nativo em PT-BR',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, (call) async {
      _appsChannelCalls.add(call);
      if (call.method == 'getAppVersion') return '1.0.1';
      return null;
    });
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Versão 1.0.1'), findsOneWidget);
  });

  testWidgets(
      'outro versionName (9.8.7) tambem eh exibido — prova que nao ha '
      '1.0.0 hardcoded', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, (call) async {
      _appsChannelCalls.add(call);
      if (call.method == 'getAppVersion') return '9.8.7';
      return null;
    });
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Versão 9.8.7'), findsOneWidget);
    expect(find.text('Versão 1.0.0'), findsNothing);
  });

  testWidgets(
      'falha do canal nativo ao ler getAppVersion nao causa crash e nao '
      'exibe versao falsa', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, (call) async {
      _appsChannelCalls.add(call);
      if (call.method == 'getAppVersion') {
        throw PlatformException(code: 'VERSION_ERROR');
      }
      return null;
    });
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Versão 1.0.0'), findsNothing);
    expect(find.textContaining('Versão'), findsNothing);
  });

  testWidgets('card Sobre exibe tagline Prepare Analise Jogue',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Prepare. Analise. Jogue.'), findsOneWidget);
  });

  testWidgets('card Sobre exibe disclaimer de nao alteracao de jogos',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(
      find.text('Não altera jogos de terceiros automaticamente.'),
      findsOneWidget,
    );
  });

  testWidgets('CTA ABRIR AJUSTES nao aparece mais na aba Configuracoes',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('ABRIR AJUSTES'), findsNothing);
  });

  testWidgets('placeholder CFG nao aparece na aba Configuracoes',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Preferências em preparação'), findsNothing);
  });

  testWidgets('card Idioma aparece na aba Configuracoes como funcionalidade real',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Idioma do app'), findsOneWidget);
  });

  testWidgets('card Sobre exibe item Politica de Privacidade', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Política de Privacidade'), findsOneWidget);
  });

  testWidgets('card Sobre exibe acao Ver politica para politica de privacidade',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Ver política'), findsOneWidget);
    expect(find.text('Em preparação'), findsNothing);
  });

  testWidgets(
      'tocar em Politica de Privacidade abre a URL publica via canal nativo',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    _appsChannelCalls.clear();

    final privacyLabel = find.text('Política de Privacidade');
    await tester.ensureVisible(privacyLabel);
    await tester.pumpAndSettle();
    await tester.tap(privacyLabel);
    await tester.pumpAndSettle();

    expect(_appsChannelCalls, hasLength(1));
    expect(_appsChannelCalls.single.method, 'openUrl');
    expect(
      _appsChannelCalls.single.arguments,
      {'url': 'https://allappsengineer.github.io/apex-booster-plus/privacy/'},
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'com idioma EN tocar em Privacy Policy abre /privacy/en/',
      (tester) async {
    languageNotifier.value = AppLanguage.en;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    _appsChannelCalls.clear();

    final privacyLabel = find.text('Privacy Policy');
    await tester.ensureVisible(privacyLabel);
    await tester.pumpAndSettle();
    await tester.tap(privacyLabel);
    await tester.pumpAndSettle();

    expect(_appsChannelCalls, hasLength(1));
    expect(_appsChannelCalls.single.method, 'openUrl');
    expect(
      _appsChannelCalls.single.arguments,
      {'url': 'https://allappsengineer.github.io/apex-booster-plus/privacy/en/'},
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'com idioma ES tocar em Politica de Privacidad abre /privacy/es/',
      (tester) async {
    languageNotifier.value = AppLanguage.es;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    _appsChannelCalls.clear();

    final privacyLabel = find.text('Política de Privacidad');
    await tester.ensureVisible(privacyLabel);
    await tester.pumpAndSettle();
    await tester.tap(privacyLabel);
    await tester.pumpAndSettle();

    expect(_appsChannelCalls, hasLength(1));
    expect(_appsChannelCalls.single.method, 'openUrl');
    expect(
      _appsChannelCalls.single.arguments,
      {'url': 'https://allappsengineer.github.io/apex-booster-plus/privacy/es/'},
    );
    expect(tester.takeException(), isNull);
  });

  // ─── Avalie o aplicativo — APEX-FEEDBACK-U2B ────────────────────────────────

  const playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.allappsengineer.apexboosterplus';

  testWidgets('card Sobre exibe item Avalie o Apex Booster+ em PT-BR',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Avalie o Apex Booster+'), findsOneWidget);
  });

  testWidgets('card Sobre exibe item Rate Apex Booster+ em EN', (tester) async {
    languageNotifier.value = AppLanguage.en;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Rate Apex Booster+'), findsOneWidget);
  });

  testWidgets('card Sobre exibe item Califica Apex Booster+ em ES',
      (tester) async {
    languageNotifier.value = AppLanguage.es;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Califica Apex Booster+'), findsOneWidget);
  });

  testWidgets(
      'tocar em Avalie o Apex Booster+ abre a Play Store via canal nativo',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    _appsChannelCalls.clear();

    final rateLabel = find.text('Avalie o Apex Booster+');
    await tester.ensureVisible(rateLabel);
    await tester.pumpAndSettle();
    await tester.tap(rateLabel);
    await tester.pumpAndSettle();

    expect(_appsChannelCalls, hasLength(1));
    expect(_appsChannelCalls.single.method, 'openUrl');
    expect(_appsChannelCalls.single.arguments, {'url': playStoreUrl});
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'falha ao abrir Play Store (ACTIVITY_NOT_FOUND) exibe erro sem crash',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appsChannel, (call) async {
      _appsChannelCalls.add(call);
      if (call.method == 'openUrl') {
        throw PlatformException(
          code: 'ACTIVITY_NOT_FOUND',
          message: 'No app can open this URL',
        );
      }
      return null;
    });

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    final rateLabel = find.text('Avalie o Apex Booster+');
    await tester.ensureVisible(rateLabel);
    await tester.pumpAndSettle();
    await tester.tap(rateLabel);
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível abrir a Google Play.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Politica de Privacidade continua funcionando apos adicao do item Avaliar',
      (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    _appsChannelCalls.clear();

    final privacyLabel = find.text('Política de Privacidade');
    await tester.ensureVisible(privacyLabel);
    await tester.pumpAndSettle();
    await tester.tap(privacyLabel);
    await tester.pumpAndSettle();

    expect(_appsChannelCalls, hasLength(1));
    expect(_appsChannelCalls.single.method, 'openUrl');
    expect(
      _appsChannelCalls.single.arguments,
      {'url': 'https://allappsengineer.github.io/apex-booster-plus/privacy/'},
    );
    expect(tester.takeException(), isNull);
  });
}
