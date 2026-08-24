import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'onboarding_service.dart';

/// Distinguishes why an onboarding screen is being shown, so every screen
/// can react correctly to its Skip/CTA action.
enum OnboardingMode {
  /// Splash → onboarding, either a fresh install or an app upgrade that
  /// requires re-showing a newer onboarding version. Finishing persists
  /// completion and navigates to Home.
  firstRunOrUpgrade,

  /// Manually launched from Configurações ("Ver introdução novamente").
  /// Finishing must not alter any persisted onboarding state and must
  /// return to wherever it was launched from.
  replay,
}

/// Reads an [OnboardingMode] out of a go_router `state.extra`, defaulting
/// to [OnboardingMode.firstRunOrUpgrade] for any missing/unexpected value.
/// This default is intentional: it is the safe direction to fail in — a
/// wrong default toward [OnboardingMode.replay] could let a first-time user
/// finish onboarding without ever persisting completion.
OnboardingMode onboardingModeFrom(Object? extra) =>
    extra is OnboardingMode ? extra : OnboardingMode.firstRunOrUpgrade;

/// Terminal action for any onboarding screen (Skip on Welcome, or the final
/// CTA on Permissions). Persists completion and goes Home for
/// [OnboardingMode.firstRunOrUpgrade]; for [OnboardingMode.replay], pops
/// back to wherever the replay was launched from without writing state.
Future<void> finishOnboarding(BuildContext context, OnboardingMode mode) async {
  if (mode == OnboardingMode.firstRunOrUpgrade) {
    final prefs = await SharedPreferences.getInstance();
    await OnboardingService(prefs).completeV2();
    if (context.mounted) context.go('/home');
  } else {
    while (context.canPop()) {
      context.pop();
    }
  }
}
