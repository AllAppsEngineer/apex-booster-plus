// APEX-FEEDBACK-U1B — WelcomeScreen used to lay out its hero + feature cards
// + CTA with fixed Spacer() widgets and no scroll fallback, which the
// onboarding audit flagged as an overflow risk in landscape / large text
// (mirroring the already-fixed TABLET-LANDSCAPE-OVERFLOW-U1 bug in
// PrepararTab's game selector). These tests pin the fix: an
// Expanded+SingleChildScrollView holds the scrollable content while the CTA
// stays fixed outside the scroll area, so neither can overflow.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/welcome/welcome_screen.dart';

GoRouter _buildRouter() => GoRouter(
      initialLocation: '/welcome',
      routes: [
        GoRoute(
          path: '/welcome',
          builder: (context, state) =>
              const WelcomeScreen(mode: OnboardingMode.firstRunOrUpgrade),
        ),
        GoRoute(
          path: '/how-it-works',
          builder: (context, state) =>
              const Scaffold(body: Text('HOW_IT_WORKS_STUB')),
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

  testWidgets('CTA principal e o botao Pular permanecem visiveis em landscape',
      (tester) async {
    await _pump(tester, viewport: const Size(900, 420));
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.byType(TextButton), findsOneWidget);
  });
}
