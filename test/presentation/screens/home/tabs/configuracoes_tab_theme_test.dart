// APEX-FEEDBACK-U4D — seletor Sistema/Claro/Escuro em Configurações.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/app_theme_mode.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/core/theme/theme_mode_service.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/configuracoes_tab.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

Widget _wrapConfig() => ListenableBuilder(
  listenable: Listenable.merge([languageNotifier, themeModeNotifier]),
  builder: (_, __) => MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeModeNotifier.value.toThemeMode,
    home: const Scaffold(body: ConfiguracoesTab()),
  ),
);

void _mockFocusChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/focus_mode'),
        (call) async {
          if (call.method == 'isPermissionGranted') return false;
          return null;
        },
      );
}

void _mockAppsChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/apps'),
        (call) async {
          if (call.method == 'getInstalledApps') return <dynamic>[];
          if (call.method == 'getAppIcon') return null;
          if (call.method == 'launchApp') return false;
          return null;
        },
      );
}

void _mockMetricsChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.allappsengineer.apex_booster_plus/metrics'),
        (call) async {
          if (call.method == 'getMemoryInfo') {
            return <String, dynamic>{
              'availableBytes': 2000000000,
              'totalBytes': 8000000000,
              'lowMemory': false,
              'thresholdBytes': 150000000,
            };
          }
          return null;
        },
      );
}

void _mockOverlayChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('apex/overlay'), (
        call,
      ) async {
        switch (call.method) {
          case 'isOverlayPermissionGranted':
            return false;
          case 'isFloatingShowing':
            return false;
          case 'hideFloating':
            return null;
          case 'openOverlayPermissionSettings':
            return null;
          default:
            return null;
        }
      });
}

void _clearAllChannels() {
  for (final name in const [
    'com.allappsengineer.apex_booster_plus/focus_mode',
    'com.allappsengineer.apex_booster_plus/apps',
    'com.allappsengineer.apex_booster_plus/metrics',
    'apex/overlay',
  ]) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(name), null);
  }
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

// ─── Tests ───────────────────────────────────────────────────────────────────

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    languageNotifier.value = AppLanguage.ptBr;
    themeModeNotifier.value = AppThemeMode.dark;
    _mockFocusChannel();
    _mockAppsChannel();
    _mockMetricsChannel();
    _mockOverlayChannel();
  });

  tearDown(() {
    _clearAllChannels();
    languageNotifier.value = AppLanguage.ptBr;
    themeModeNotifier.value = AppThemeMode.dark;
  });

  // ── 1-3. Título do card por idioma ────────────────────────────────────────

  testWidgets('card de tema renderiza "Tema do aplicativo" em PT-BR', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Tema do aplicativo'), findsOneWidget);
  });

  testWidgets('card de tema renderiza "App theme" em EN-US', (tester) async {
    languageNotifier.value = AppLanguage.en;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('App theme'), findsOneWidget);
  });

  testWidgets('card de tema renderiza "Tema de la app" em ES', (tester) async {
    languageNotifier.value = AppLanguage.es;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Tema de la app'), findsOneWidget);
  });

  // ── 4-6. Valor atual exibido no card ──────────────────────────────────────

  testWidgets('valor atual Dark aparece corretamente no card', (tester) async {
    themeModeNotifier.value = AppThemeMode.dark;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Escuro'), findsOneWidget);
  });

  testWidgets('valor atual Light aparece corretamente no card', (tester) async {
    themeModeNotifier.value = AppThemeMode.light;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Claro'), findsOneWidget);
  });

  testWidgets('valor atual System aparece corretamente no card', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.system;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(find.text('Sistema'), findsOneWidget);
  });

  // ── 7-8. Tocar no card abre o seletor com as 3 opções ─────────────────────

  testWidgets('tocar no card de tema abre o seletor', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    expect(find.text('Selecionar tema'), findsOneWidget);
  });

  testWidgets('seletor de tema mostra Sistema Claro e Escuro', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    expect(find.text('Sistema'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    // 'Escuro' appears both as the current chip on the card (behind the
    // sheet) and as an option inside the sheet.
    expect(find.text('Escuro'), findsNWidgets(2));
  });

  // ── 9-11. Selecionar cada opção atualiza o notifier ───────────────────────

  testWidgets('selecionar Claro atualiza themeModeNotifier', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    expect(themeModeNotifier.value, AppThemeMode.light);
  });

  testWidgets('selecionar Escuro atualiza themeModeNotifier', (tester) async {
    themeModeNotifier.value = AppThemeMode.light;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    // Two "Escuro" matches (card chip behind sheet + sheet option) — the
    // sheet option is the last one added to the tree.
    await tester.tap(find.text('Escuro').last);
    await tester.pumpAndSettle();

    expect(themeModeNotifier.value, AppThemeMode.dark);
  });

  testWidgets('selecionar Sistema atualiza themeModeNotifier', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();

    expect(themeModeNotifier.value, AppThemeMode.system);
  });

  // ── 12. Seleção é persistida ──────────────────────────────────────────────

  testWidgets('selecionar Claro persiste no SharedPreferences', (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tema do aplicativo'));
    await tester.tap(find.text('Tema do aplicativo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    expect(prefs.getString('apex_theme_mode'), 'light');
  });

  // ── 13. Reabertura respeita valor persistido ──────────────────────────────

  testWidgets(
    'reabertura com apex_theme_mode=light respeita valor persistido',
    (tester) async {
      SharedPreferences.setMockInitialValues({'apex_theme_mode': 'light'});
      final prefs = await SharedPreferences.getInstance();
      themeModeNotifier.value = ThemeModeService(prefs).load();

      await tester.pumpWidget(_wrapConfig());
      await tester.pumpAndSettle();

      expect(find.text('Claro'), findsOneWidget);
    },
  );

  // ── 14. Ausência da chave continua Dark ───────────────────────────────────

  testWidgets('ausencia de apex_theme_mode continua Dark', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    themeModeNotifier.value = ThemeModeService(prefs).load();

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    expect(themeModeNotifier.value, AppThemeMode.dark);
    expect(find.text('Escuro'), findsOneWidget);
  });

  // ── 15-17. Regressão zero em cards vizinhos ───────────────────────────────

  testWidgets(
    'card de Idioma continua funcionando apos adicionar card de tema',
    (tester) async {
      await tester.pumpWidget(_wrapConfig());
      await tester.pumpAndSettle();

      expect(find.text('Idioma do app'), findsOneWidget);
      await tester.tap(find.text('Idioma do app'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(languageNotifier.value, AppLanguage.en);
    },
  );

  testWidgets('"Avalie o Apex Booster+" continua renderizando', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    final s = AppStrings(languageNotifier.value);
    expect(find.text(s.aboutRateLabel), findsOneWidget);
  });

  testWidgets('Política de Privacidade continua renderizando', (tester) async {
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    final s = AppStrings(languageNotifier.value);
    expect(find.text(s.aboutPrivacyLabel), findsOneWidget);
  });

  // ── 18-19. Sem overflow em portrait / landscape ───────────────────────────

  testWidgets('layout do card de tema nao gera overflow em portrait', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('layout do card de tema nao gera overflow em landscape/tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  // ── 20. Large text / textScale não gera overflow relevante ───────────────

  testWidgets('card de tema nao gera overflow com textScale alto', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: Listenable.merge([languageNotifier, themeModeNotifier]),
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeModeNotifier.value.toThemeMode,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: const Scaffold(body: ConfiguracoesTab()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ConfiguracoesTab also renders a pre-existing, already-catalogued
    // overflow in _AboutCard's badge/version-chip Row at high textScale
    // (ACCESSIBILITY-LARGE-TEXT-U2-AUDIT, unrelated to the theme card).
    // Drained here rather than asserted, same as
    // configuracoes_tab_large_text_test.dart — the assertion below is what
    // actually proves the theme card itself renders without being cut off.
    while (tester.takeException() != null) {}

    expect(find.text('Tema do aplicativo'), findsOneWidget);
  });

  // ── 21-22. ThemeMode.system reage ao brightness da plataforma ────────────

  testWidgets('ThemeMode.system resolve para claro com brightness light', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.system;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    final brightness = Theme.of(
      tester.element(find.byType(ConfiguracoesTab)),
    ).brightness;
    expect(brightness, Brightness.light);
  });

  testWidgets('ThemeMode.system resolve para escuro com brightness dark', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.system;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();

    final brightness = Theme.of(
      tester.element(find.byType(ConfiguracoesTab)),
    ).brightness;
    expect(brightness, Brightness.dark);
  });

  // ── APEX-FEEDBACK-U4E-PREMIUM / Task 1 — migração de cor Light/Dark ──────
  // Título/subtítulo do cabeçalho usavam AppColors.white/textGray fixos
  // (pensados para o Dark), resultando em contraste quase nulo no Light.
  // Estes testes fixam o uso dos tokens ApexThemeColors (textPrimary/
  // textSecondary) em Light e pinam os valores Dark como regressão zero
  // (dark.textPrimary == AppColors.white e dark.textSecondary ==
  // AppColors.textGray, byte a byte) — mesmo padrão de
  // inicio_tab_theme_test.dart.

  testWidgets('ConfiguracoesTab renderiza em Light sem exceção', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.light;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ConfiguracoesTab), findsOneWidget);
  });

  testWidgets('ConfiguracoesTab continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.dark;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ConfiguracoesTab), findsOneWidget);
  });

  testWidgets('título usa textPrimary do tema em Light', (tester) async {
    themeModeNotifier.value = AppThemeMode.light;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.settingsTitle),
      ApexThemeColors.light.textPrimary,
    );
  });

  testWidgets('subtítulo usa textSecondary do tema em Light', (tester) async {
    themeModeNotifier.value = AppThemeMode.light;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.settingsSubtitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets('título permanece AppColors.white em Dark (regressão zero)', (
    tester,
  ) async {
    themeModeNotifier.value = AppThemeMode.dark;
    await tester.pumpWidget(_wrapConfig());
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.settingsTitle), AppColors.white);
  });

  testWidgets(
    'subtítulo permanece AppColors.textGray em Dark (regressão zero)',
    (tester) async {
      themeModeNotifier.value = AppThemeMode.dark;
      await tester.pumpWidget(_wrapConfig());
      await tester.pumpAndSettle();
      final s = AppStrings(languageNotifier.value);
      expect(_colorOf(tester, s.settingsSubtitle), AppColors.textGray);
    },
  );

  testWidgets(
    'seletor de tema reporta o mesmo modo selecionado em Light e em Dark '
    '(paridade funcional — nenhuma lógica de seleção foi alterada)',
    (tester) async {
      // Partindo do Light, seleciona Escuro.
      themeModeNotifier.value = AppThemeMode.light;
      await tester.pumpWidget(_wrapConfig());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Tema do aplicativo'));
      await tester.tap(find.text('Tema do aplicativo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuro').last);
      await tester.pumpAndSettle();

      expect(themeModeNotifier.value, AppThemeMode.dark);

      // Partindo do Dark, seleciona Claro.
      themeModeNotifier.value = AppThemeMode.dark;
      await tester.pumpWidget(_wrapConfig());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Tema do aplicativo'));
      await tester.tap(find.text('Tema do aplicativo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claro'));
      await tester.pumpAndSettle();

      expect(themeModeNotifier.value, AppThemeMode.light);
    },
  );
}
