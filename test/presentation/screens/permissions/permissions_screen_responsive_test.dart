// APEX-FEEDBACK-U1B — PermissionsScreen already used the safe
// Expanded+SingleChildScrollView+fixed-CTA pattern before this change; these
// tests just revalidate it still holds after adding the info note and the
// new final CTA copy ("IR PARA O APEX").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/permissions/permissions_screen.dart';

GoRouter _buildRouter() => GoRouter(
      initialLocation: '/permissions',
      routes: [
        GoRoute(
          path: '/permissions',
          builder: (context, state) =>
              const PermissionsScreen(mode: OnboardingMode.firstRunOrUpgrade),
        ),
        GoRoute(
          path: '/core-features',
          builder: (context, state) =>
              const Scaffold(body: Text('CORE_FEATURES_STUB')),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HOME_STUB')),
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

  testWidgets('landscape curto sem overflow com nota de permissoes adicionada',
      (tester) async {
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
