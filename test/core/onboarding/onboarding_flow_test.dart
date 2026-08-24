import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_flow.dart';

void main() {
  group('onboardingModeFrom', () {
    test('returns firstRunOrUpgrade for null extra', () {
      expect(onboardingModeFrom(null), OnboardingMode.firstRunOrUpgrade);
    });

    test('returns firstRunOrUpgrade for an unexpected extra type', () {
      expect(onboardingModeFrom('not a mode'), OnboardingMode.firstRunOrUpgrade);
      expect(onboardingModeFrom(42), OnboardingMode.firstRunOrUpgrade);
    });

    test('returns firstRunOrUpgrade when explicitly passed', () {
      expect(
        onboardingModeFrom(OnboardingMode.firstRunOrUpgrade),
        OnboardingMode.firstRunOrUpgrade,
      );
    });

    test('returns replay when explicitly passed', () {
      expect(onboardingModeFrom(OnboardingMode.replay), OnboardingMode.replay);
    });
  });
}
