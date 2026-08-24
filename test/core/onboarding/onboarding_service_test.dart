import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/onboarding/onboarding_service.dart';

void main() {
  group('OnboardingService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('isDone returns false when nothing is saved', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.isDone(), false);
    });

    test('isDone returns false when key is explicitly set to false', () async {
      SharedPreferences.setMockInitialValues({'apex_onboarding_done': false});
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.isDone(), false);
    });

    test('isDone returns true when key is already saved as true', () async {
      SharedPreferences.setMockInitialValues({'apex_onboarding_done': true});
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.isDone(), true);
    });

    test('markDone persists onboarding completion', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      await service.markDone();
      expect(service.isDone(), true);
    });

    test('markDone is idempotent: calling twice still returns true', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      await service.markDone();
      await service.markDone();
      expect(service.isDone(), true);
    });

    test('new instance reads same persisted value', () async {
      final prefs = await SharedPreferences.getInstance();
      await OnboardingService(prefs).markDone();
      final service2 = OnboardingService(prefs);
      expect(service2.isDone(), true);
    });
  });

  // ─── Onboarding v2 versioning — APEX-FEEDBACK-U1B ───────────────────────────

  group('OnboardingService v2', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('version defaults to 0 when nothing is saved', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.version(), 0);
    });

    test('needsOnboarding is true on a fresh install (version absent)', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.needsOnboarding(), true);
    });

    test(
        'needsOnboarding is true when done=true but version is absent '
        '(pre-v2 user)', () async {
      SharedPreferences.setMockInitialValues({'apex_onboarding_done': true});
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.isDone(), true);
      expect(service.needsOnboarding(), true);
    });

    test('needsOnboarding is false when version == currentVersion (2)', () async {
      SharedPreferences.setMockInitialValues({'apex_onboarding_version': 2});
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.needsOnboarding(), false);
    });

    test('needsOnboarding is false when version is above currentVersion', () async {
      SharedPreferences.setMockInitialValues({'apex_onboarding_version': 5});
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      expect(service.needsOnboarding(), false);
    });

    test('completeV2 persists both apex_onboarding_done and version=2', () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      await service.completeV2();
      expect(service.isDone(), true);
      expect(service.version(), OnboardingService.currentVersion);
      expect(service.needsOnboarding(), false);
    });

    test('markDone alone does not affect version (old boolean-only path stays isolated)',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final service = OnboardingService(prefs);
      await service.markDone();
      expect(service.isDone(), true);
      expect(service.version(), 0);
      expect(service.needsOnboarding(), true);
    });
  });
}
