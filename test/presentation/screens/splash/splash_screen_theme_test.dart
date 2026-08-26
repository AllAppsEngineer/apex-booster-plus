// APEX-FEEDBACK-U4E-PREMIUM Task 5 — migração do Light theme na
// SplashScreen. O título "APEX BOOSTER+" usava AppColors.apexGreen fixo
// (2.28:1 contra branco — abaixo da barra de 3:1 para texto grande). Estes
// testes fixam o uso de greenOnContainerLight em Light e pinam o valor Dark
// como regressão zero. Cores são amostradas logo após o primeiro frame
// (antes dos 1200ms de auto-navegação); em seguida o teste avança o tempo
// até a navegação real ocorrer, para não deixar Timers pendentes (a mesma
// necessidade coberta por splash_screen_onboarding_v2_test.dart).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/screens/splash/splash_screen.dart';

GoRouter _buildRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const Scaffold(body: Text('WELCOME_STUB')),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const Scaffold(body: Text('HOME_STUB')),
    ),
  ],
);

Widget _wrap(ThemeData theme) =>
    MaterialApp.router(theme: theme, routerConfig: _buildRouter());

Color? _titleColor(WidgetTester tester) =>
    tester.widget<Text>(find.text('APEX BOOSTER+')).style?.color;

void main() {
  setUp(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  tearDown(() async {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('SplashScreen renderiza em Light sem exceção', (tester) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets('SplashScreen continua renderizando em Dark sem exceção', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets('título da marca usa greenOnContainerLight em Light', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_titleColor(tester), ApexThemeColors.light.greenOnContainerLight);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'título da marca permanece AppColors.apexGreen em Dark (regressão zero)',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_titleColor(tester), AppColors.apexGreen);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'fundo do Scaffold segue scaffoldBackgroundColor do tema em Light',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump(const Duration(milliseconds: 200));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ApexThemeColors.light.background);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'fundo do Scaffold permanece AppColors.background em Dark (regressão zero)',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump(const Duration(milliseconds: 200));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, AppColors.background);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });
}
