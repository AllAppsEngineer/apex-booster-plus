// APEX-FEEDBACK-U1B — CoreFeaturesScreen is new and was built from the start
// with the Expanded+SingleChildScrollView+fixed-CTA pattern (no Spacer-based
// layout), matching the fix applied to Welcome/HowItWorks. These tests
// confirm it holds up in landscape and at large text scale.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/core_features/core_features_screen.dart';

GoRouter _buildRouter() => GoRouter(
      initialLocation: '/core-features',
      routes: [
        GoRoute(
          path: '/core-features',
          builder: (context, state) =>
              const CoreFeaturesScreen(mode: OnboardingMode.firstRunOrUpgrade),
        ),
        GoRoute(
          path: '/how-it-works',
          builder: (context, state) =>
              const Scaffold(body: Text('HOW_IT_WORKS_STUB')),
        ),
        GoRoute(
          path: '/permissions',
          builder: (context, state) =>
              const Scaffold(body: Text('PERMISSIONS_STUB')),
        ),
      ],
    );

Future<void> _pump(
  WidgetTester tester, {
  required Size viewport,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: _buildRouter(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets('portrait sem overflow', (tester) async {
    await _pump(tester, viewport: const Size(480, 1000));
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape curto sem overflow', (tester) async {
    await _pump(tester, viewport: const Size(900, 420));
    expect(tester.takeException(), isNull);
  });

  testWidgets('texto grande (textScale 2.0) sem overflow', (tester) async {
    await _pump(tester, viewport: const Size(480, 1000), textScale: 2.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('texto grande em landscape curto sem overflow', (tester) async {
    await _pump(tester, viewport: const Size(900, 420), textScale: 2.0);
    expect(tester.takeException(), isNull);
  });
}
