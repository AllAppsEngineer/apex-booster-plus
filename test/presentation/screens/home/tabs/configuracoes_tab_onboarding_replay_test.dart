import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';
import 'package:apex_booster_plus/presentation/screens/core_features/core_features_screen.dart';
import 'package:apex_booster_plus/presentation/screens/home/home_screen.dart';
import 'package:apex_booster_plus/presentation/screens/home/tabs/configuracoes_tab.dart';
import 'package:apex_booster_plus/presentation/screens/how_it_works/how_it_works_screen.dart';
import 'package:apex_booster_plus/presentation/screens/permissions/permissions_screen.dart';
import 'package:apex_booster_plus/presentation/screens/welcome/welcome_screen.dart';

const _ptBr = AppStrings(AppLanguage.ptBr);

// Same channel mocks as home_screen_test.dart — Settings and its sibling tabs
// depend on these native channels.
void _mockChannels() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('apex/overlay'),
    (call) async {
      switch (call.method) {
        case 'isOverlayPermissionGranted':
          return false;
        case 'isFloatingShowing':
          return false;
        default:
          return null;
      }
    },
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('apex/capture'),
    (call) async => call.method == 'isSessionArmed' ? false : null,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('com.allappsengineer.apex_booster_plus/focus_mode'),
    (call) async => call.method == 'isPermissionGranted' ? false : null,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('com.allappsengineer.apex_booster_plus/apps'),
    (call) async {
      if (call.method == 'getInstalledApps') return <dynamic>[];
      if (call.method == 'getAppIcon') return null;
      if (call.method == 'launchApp') return false;
      return null;
    },
  );
  messenger.setMockMethodCallHandler(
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

void _clearChannels() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'apex/overlay',
    'apex/capture',
    'com.allappsengineer.apex_booster_plus/focus_mode',
    'com.allappsengineer.apex_booster_plus/apps',
    'com.allappsengineer.apex_booster_plus/metrics',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(name), null);
  }
}

/// Full router mirroring app_router.dart's Home + onboarding sub-chain, so
/// replay can be driven end-to-end (Settings -> Welcome -> ... -> back to Home).
GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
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
    ],
  );
}

void main() {
  setUp(() {
    // Seed as an already-completed v2 onboarding, matching the only real
    // scenario in which "Ver introdução novamente" is reachable.
    SharedPreferences.setMockInitialValues({
      'apex_onboarding_done': true,
      'apex_onboarding_version': 2,
    });
    _mockChannels();
  });

  tearDown(() {
    _clearChannels();
    languageNotifier.value = AppLanguage.ptBr;
  });

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: _buildRouter()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Config.'));
    await tester.pumpAndSettle();
  }

  testWidgets('card "Ver introducao novamente" aparece em Configuracoes',
      (tester) async {
    await openSettings(tester);
    expect(find.text(_ptBr.settingsReplayOnboardingTitle), findsOneWidget);
  });

  testWidgets('tocar no card empurra /welcome em modo REPLAY', (tester) async {
    await openSettings(tester);

    await tester.ensureVisible(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.tap(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    final welcome = tester.widget<WelcomeScreen>(find.byType(WelcomeScreen));
    expect(welcome.mode, OnboardingMode.replay);
  });

  testWidgets(
      'percorrer o replay completo ate o CTA final nao altera '
      'apex_onboarding_done/version e retorna a Configuracoes', (tester) async {
    await openSettings(tester);

    await tester.ensureVisible(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.tap(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);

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

    // Returned to Home/Settings — the whole onboarding chain popped off.
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(HowItWorksScreen), findsNothing);
    expect(find.byType(CoreFeaturesScreen), findsNothing);
    expect(find.byType(PermissionsScreen), findsNothing);
    expect(find.byType(ConfiguracoesTab), findsOneWidget);
    expect(find.text(_ptBr.settingsTitle), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('apex_onboarding_done'), true);
    expect(prefs.getInt('apex_onboarding_version'), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular durante o replay tambem retorna sem alterar estado',
      (tester) async {
    await openSettings(tester);

    await tester.ensureVisible(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.tap(find.text(_ptBr.settingsReplayOnboardingTitle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_ptBr.welcomeCtaSkip));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(ConfiguracoesTab), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('apex_onboarding_done'), true);
    expect(prefs.getInt('apex_onboarding_version'), 2);
  });
}
