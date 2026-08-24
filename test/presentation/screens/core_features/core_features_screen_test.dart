import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/core_features/core_features_screen.dart';

const _ptBr = AppStrings(AppLanguage.ptBr);

/// Router with a stub "start" screen that navigates into /core-features with
/// an explicit [OnboardingMode], plus a stub /permissions that records the
/// extra it received — used to verify the CTA forwards mode correctly.
GoRouter _buildRouter({required OnboardingMode startMode}) {
  OnboardingMode? receivedOnPermissions;
  return GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(
        path: '/start',
        builder: (context, state) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => context.go('/core-features', extra: startMode),
              child: const Text('GO_CORE_FEATURES'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/core-features',
        builder: (context, state) => CoreFeaturesScreen(
          mode: onboardingModeFrom(state.extra),
        ),
      ),
      GoRoute(
        path: '/how-it-works',
        builder: (context, state) =>
            const Scaffold(body: Text('HOW_IT_WORKS_STUB')),
      ),
      GoRoute(
        path: '/permissions',
        builder: (context, state) {
          receivedOnPermissions = onboardingModeFrom(state.extra);
          return Scaffold(
            body: Text('PERMISSIONS_STUB:${receivedOnPermissions.toString()}'),
          );
        },
      ),
    ],
  );
}

void main() {
  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  Future<void> pumpToCoreFeatures(
    WidgetTester tester, {
    OnboardingMode startMode = OnboardingMode.firstRunOrUpgrade,
  }) async {
    final router = _buildRouter(startMode: startMode);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GO_CORE_FEATURES'));
    await tester.pumpAndSettle();
  }

  testWidgets('exibe os 4 cards de recursos principais', (tester) async {
    await pumpToCoreFeatures(tester);

    expect(find.text(_ptBr.coreFeaturesCardLibraryTitle), findsOneWidget);
    expect(find.text(_ptBr.coreFeaturesCardScanTitle), findsOneWidget);
    expect(find.text(_ptBr.coreFeaturesCardGfxTitle), findsOneWidget);
    expect(find.text(_ptBr.coreFeaturesCardStudioTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exibe o CTA Continuar', (tester) async {
    await pumpToCoreFeatures(tester);
    expect(find.text(_ptBr.coreFeaturesCta), findsOneWidget);
  });

  testWidgets('CTA repassa OnboardingMode.firstRunOrUpgrade para /permissions',
      (tester) async {
    await pumpToCoreFeatures(
      tester,
      startMode: OnboardingMode.firstRunOrUpgrade,
    );

    await tester.tap(find.text(_ptBr.coreFeaturesCta));
    await tester.pumpAndSettle();

    expect(
      find.text('PERMISSIONS_STUB:${OnboardingMode.firstRunOrUpgrade}'),
      findsOneWidget,
    );
  });

  testWidgets('CTA repassa OnboardingMode.replay para /permissions',
      (tester) async {
    await pumpToCoreFeatures(tester, startMode: OnboardingMode.replay);

    await tester.tap(find.text(_ptBr.coreFeaturesCta));
    await tester.pumpAndSettle();

    expect(
      find.text('PERMISSIONS_STUB:${OnboardingMode.replay}'),
      findsOneWidget,
    );
  });
}
