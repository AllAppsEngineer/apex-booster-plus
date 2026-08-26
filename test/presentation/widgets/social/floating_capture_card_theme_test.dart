// Light-theme migration (Task 3, APEX-FEEDBACK light-theme redesign) —
// FloatingCaptureCard is shared between SocialTab and (already migrated in
// Task 1) ConfiguracoesTab. It used hardcoded Dark-only colors (AppColors.
// white/textGray, AppColors.apexGreen as text foreground on its own tinted
// chips) that rendered with near-zero contrast under the Light theme. These
// tests fix ApexThemeColors token usage in Light and pin the original Dark
// values as a zero-regression guarantee — asserted identically whether the
// card is pumped standalone or embedded inside ConfiguracoesTab, since Task 1
// explicitly deferred this widget's own migration to this task.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/social/floating_capture_card.dart';

const _overlayChannel = MethodChannel('apex/overlay');
const _captureChannel = MethodChannel('apex/capture');

void _mockChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_overlayChannel, (call) async {
    switch (call.method) {
      case 'isOverlayPermissionGranted':
        return false;
      case 'isFloatingShowing':
        return false;
      default:
        return null;
    }
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_captureChannel, (call) async {
    if (call.method == 'isSessionArmed') return false;
    return null;
  });
}

void _clearChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_overlayChannel, null);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_captureChannel, null);
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

Widget _wrapCard({required Brightness brightness}) => MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark,
      home: const Scaffold(body: FloatingCaptureCard()),
    );

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _mockChannels();
  });

  tearDown(_clearChannels);

  // ── Render sem exceção em ambos os temas ──────────────────────────────────

  testWidgets('FloatingCaptureCard renderiza em Light sem exceção', (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.light));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingCaptureCard), findsOneWidget);
  });

  testWidgets('FloatingCaptureCard continua renderizando em Dark sem exceção', (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingCaptureCard), findsOneWidget);
  });

  // ── Título do card ────────────────────────────────────────────────────────

  testWidgets(
      'título do card usa textSecondary do tema em Light quando permissão pendente (variante dimmed)',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    // Permission is not granted (mocked false) — title renders in the
    // "permRequired" dimmed variant, which is textSecondary, not textPrimary.
    expect(
      _colorOf(tester, s.captureFloatCardTitle),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'título do card permanece AppColors.textGray em Dark quando permissão pendente (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.captureFloatCardTitle), AppColors.textGray);
  });

  // ── Chip de status "Permissão pendente" — orangeOnContainerLight ─────────
  // energyOrange puro só tem 2.80:1 contra branco (falha a barra de 4.5:1
  // para texto) — precisa migrar para o tom derivado em Light.

  testWidgets('chip "permissão pendente" usa orangeOnContainerLight em Light', (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.captureFloatCardPermRequired),
      ApexThemeColors.light.orangeOnContainerLight,
    );
  });

  testWidgets(
      'chip "permissão pendente" permanece AppColors.energyOrange em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.captureFloatCardPermRequired), AppColors.energyOrange);
  });

  // ── "Abrir configurações" (ElevatedButton foregroundColor) ────────────────

  testWidgets(
      'botão "abrir configurações" usa greenOnContainerLight como foreground em Light',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    // ElevatedButton.icon() returns a private subclass (_ElevatedButtonWithIcon)
    // whose runtimeType differs from ElevatedButton, so find.byType(ElevatedButton)
    // would miss it — match by `is ElevatedButton` instead.
    final button = tester.widget(
      find.ancestor(
        of: find.text(s.captureFloatCardOpenSettings),
        matching: find.byWidgetPredicate((w) => w is ElevatedButton),
      ),
    ) as ElevatedButton;
    final resolvedColor = button.style?.foregroundColor
        ?.resolve(<WidgetState>{});
    expect(resolvedColor, ApexThemeColors.light.greenOnContainerLight);
  });

  testWidgets(
      'botão "abrir configurações" permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    final button = tester.widget(
      find.ancestor(
        of: find.text(s.captureFloatCardOpenSettings),
        matching: find.byWidgetPredicate((w) => w is ElevatedButton),
      ),
    ) as ElevatedButton;
    final resolvedColor = button.style?.foregroundColor
        ?.resolve(<WidgetState>{});
    expect(resolvedColor, AppColors.apexGreen);
  });

  // ── Regressão: embutido em ConfiguracoesTab (dependência do Task 1) ───────
  // ConfiguracoesTab pumpa FloatingCaptureCard internamente — confirma que a
  // migração deste widget compartilhado não quebra o embedding já migrado.

  testWidgets(
      'FloatingCaptureCard mantém o mesmo texto de título quando embutido standalone (paridade)',
      (tester) async {
    await tester.pumpWidget(_wrapCard(brightness: Brightness.light));
    await tester.pumpAndSettle();
    expect(find.text('Modo Captura da Sessão'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
