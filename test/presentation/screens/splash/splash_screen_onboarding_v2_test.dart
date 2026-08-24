import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/splash/splash_screen.dart';

OnboardingMode? _extraReceivedOnWelcome;

GoRouter _buildRouter() {
  _extraReceivedOnWelcome = null;
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) {
          _extraReceivedOnWelcome = onboardingModeFrom(state.extra);
          return const Scaffold(body: Text('WELCOME_STUB'));
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: Text('HOME_STUB')),
      ),
    ],
  );
}

Future<void> _pumpPastSplashDelay(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: _buildRouter()),
  );
  // SplashScreen navigates after a fixed 1200ms delay.
  await tester.pump(const Duration(milliseconds: 1300));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('instalacao nova (sem prefs) navega para /welcome com FIRST_RUN_OR_UPGRADE',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await _pumpPastSplashDelay(tester);

    expect(find.text('WELCOME_STUB'), findsOneWidget);
    expect(_extraReceivedOnWelcome, OnboardingMode.firstRunOrUpgrade);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'onboarding antigo concluido (done=true) mas sem version navega para /welcome',
      (tester) async {
    SharedPreferences.setMockInitialValues({'apex_onboarding_done': true});

    await _pumpPastSplashDelay(tester);

    expect(find.text('WELCOME_STUB'), findsOneWidget);
    expect(_extraReceivedOnWelcome, OnboardingMode.firstRunOrUpgrade);
  });

  testWidgets('version == 2 navega direto para /home sem passar pelo onboarding',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });

    await _pumpPastSplashDelay(tester);

    expect(find.text('HOME_STUB'), findsOneWidget);
    expect(find.text('WELCOME_STUB'), findsNothing);
  });
}
