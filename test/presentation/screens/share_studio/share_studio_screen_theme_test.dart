// Light-theme migration (Task 3, APEX-FEEDBACK light-theme redesign) —
// ApexStudioScreen used hardcoded Dark-only colors (Color(0xFF050505),
// Color(0xFF555555), AppColors.apexGreen as text/icon foreground) that
// rendered with near-zero contrast once the screen is opened under the
// Light theme. These tests fix ApexThemeColors token usage in Light and pin
// the original Dark literals as a zero-regression guarantee, same pattern as
// configuracoes_tab_theme_test.dart / historico_tab_theme_test.dart.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/share_studio/share_studio_screen.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

Widget _wrapStudio({required Brightness brightness}) => MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark,
      home: const ApexStudioScreen(gameId: 'test-game'),
    );

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

Color? _iconColorOf(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // ── Render sem exceção em ambos os temas ──────────────────────────────────

  testWidgets('ApexStudioScreen renderiza em Light sem exceção', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexStudioScreen), findsOneWidget);
  });

  testWidgets('ApexStudioScreen continua renderizando em Dark sem exceção', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexStudioScreen), findsOneWidget);
  });

  // ── AppBar título/subtítulo ────────────────────────────────────────────────

  testWidgets('título do AppBar usa textPrimary do tema em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.socialStudioTitle), ApexThemeColors.light.textPrimary);
  });

  testWidgets('título do AppBar permanece Colors.white em Dark (regressão zero)', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.socialStudioTitle), Colors.white);
  });

  // ── Hint "sem mídia" abaixo do CTA ─────────────────────────────────────────

  testWidgets('hint de mídia ausente usa textSecondary do tema em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.apexStudioNoMediaHint),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets('hint de mídia ausente permanece Color(0xFF555555) em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.apexStudioNoMediaHint), const Color(0xFF555555));
  });

  // ── Botão "Adicionar mídia" (rótulo + ícone) — greenOnContainerLight ──────
  // apexGreen puro só tem 2.28:1 contra branco (falha a barra de 3:1 para
  // ícone e 4.5:1 para texto) — precisa migrar para o tom derivado em Light.

  testWidgets('rótulo "adicionar mídia" usa greenOnContainerLight em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.apexStudioAddMedia),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets('rótulo "adicionar mídia" permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(_colorOf(tester, s.apexStudioAddMedia), AppColors.apexGreen);
  });

  testWidgets('ícone "adicionar mídia" usa greenOnContainerLight em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    expect(
      _iconColorOf(tester, Icons.add_photo_alternate_outlined),
      ApexThemeColors.light.greenOnContainerLight,
    );
  });

  testWidgets('ícone "adicionar mídia" permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    expect(_iconColorOf(tester, Icons.add_photo_alternate_outlined), AppColors.apexGreen);
  });

  // ── Seções MÍDIA/TEMA (eyebrow labels) ────────────────────────────────────

  testWidgets('label de seção "MÍDIA" usa textSecondary do tema em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.apexStudioMediaSection.toUpperCase()),
      ApexThemeColors.light.textSecondary,
    );
  });

  testWidgets(
      'label de seção "MÍDIA" permanece Color(0xFF555555) em Dark (regressão zero)',
      (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.dark));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);
    expect(
      _colorOf(tester, s.apexStudioMediaSection.toUpperCase()),
      const Color(0xFF555555),
    );
  });

  // ── Video preview dialog / captures sheet: Class B, nada muda ─────────────
  // Confirma que a folha de escolha de mídia (Class C — migrada) ainda abre e
  // mostra a opção "Capturas do Apex" corretamente em Light, sem overflow ou
  // exceção — cobertura de regressão para a folha migrada nesta task.

  testWidgets('folha de escolha de mídia abre normalmente em Light', (tester) async {
    await tester.pumpWidget(_wrapStudio(brightness: Brightness.light));
    await tester.pumpAndSettle();
    final s = AppStrings(languageNotifier.value);

    final addMediaButton = find.text(s.apexStudioAddMedia);
    await tester.ensureVisible(addMediaButton);
    await tester.pumpAndSettle();
    await tester.tap(addMediaButton);
    await tester.pumpAndSettle();

    expect(find.text(s.apexStudioPickApexCapture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
