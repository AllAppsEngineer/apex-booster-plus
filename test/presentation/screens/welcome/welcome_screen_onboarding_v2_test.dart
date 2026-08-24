import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/core_features/core_features_screen.dart';
import 'package:apex_booster_plus/presentation/screens/how_it_works/how_it_works_screen.dart';
import 'package:apex_booster_plus/presentation/screens/permissions/permissions_screen.dart';
import 'package:apex_booster_plus/presentation/screens/welcome/welcome_screen.dart';

const _ptBr = AppStrings(AppLanguage.ptBr);
const _en = AppStrings(AppLanguage.en);
const _es = AppStrings(AppLanguage.es);

/// Mirrors the real onboarding sub-chain of app_router.dart
/// (welcome → how-it-works → core-features → permissions → home),
/// isolated from Splash/Home so tests can drive the flow directly.
GoRouter _buildOnboardingChainRouter() {
  return GoRouter(
    initialLocation: '/welcome',
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) =>
            WelcomeScreen(mode: onboardingModeFrom(state.extra)),
      ),
      GoRoute(
        path: '/how-it-works',
        builder: (context, state) =>
            HowItWorksScreen(mode: onboardingModeFrom(state.extra)),
      ),
      GoRoute(
        path: '/core-features',
        builder: (context, state) =>
            CoreFeaturesScreen(mode: onboardingModeFrom(state.extra)),
      ),
      GoRoute(
        path: '/permissions',
        builder: (context, state) =>
            PermissionsScreen(mode: onboardingModeFrom(state.extra)),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: Text('HOME_STUB')),
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets(
      'fluxo completo Welcome->HowItWorks->CoreFeatures->Permissions persiste '
      'done=true e version=2, e chega em /home', (tester) async {
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: _buildOnboardingChainRouter()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_ptBr.welcomeCtaStart));
    await tester.pumpAndSettle();
    expect(find.byType(HowItWorksScreen), findsOneWidget);

    await tester.tap(find.text(_ptBr.howItWorksCta));
    await tester.pumpAndSettle();
    expect(find.byType(CoreFeaturesScreen), findsOneWidget);

    await tester.tap(find.text(_ptBr.coreFeaturesCta));
    await tester.pumpAndSettle();
    expect(find.byType(PermissionsScreen), findsOneWidget);

    await tester.tap(find.text(_ptBr.permissionsFinalCta));
    await tester.pumpAndSettle();

    expect(find.text('HOME_STUB'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('apex_onboarding_done'), true);
    expect(prefs.getInt('apex_onboarding_version'), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Pular no Welcome em FIRST_RUN_OR_UPGRADE persiste conclusao e vai para /home',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: _buildOnboardingChainRouter()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_ptBr.welcomeCtaSkip));
    await tester.pumpAndSettle();

    expect(find.text('HOME_STUB'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('apex_onboarding_done'), true);
    expect(prefs.getInt('apex_onboarding_version'), 2);
  });

  testWidgets('Welcome exibe textos corretos em EN', (tester) async {
    languageNotifier.value = AppLanguage.en;
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: _buildOnboardingChainRouter()),
    );
    await tester.pumpAndSettle();

    expect(find.text(_en.welcomeCtaStart), findsOneWidget);
    expect(find.text(_en.welcomeCtaSkip), findsOneWidget);
    expect(find.text(_en.welcomeIntroLine), findsOneWidget);
  });

  testWidgets('Welcome exibe textos corretos em ES', (tester) async {
    languageNotifier.value = AppLanguage.es;
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: _buildOnboardingChainRouter()),
    );
    await tester.pumpAndSettle();

    expect(find.text(_es.welcomeCtaStart), findsOneWidget);
    expect(find.text(_es.welcomeCtaSkip), findsOneWidget);
    expect(find.text(_es.welcomeIntroLine), findsOneWidget);
  });
}
