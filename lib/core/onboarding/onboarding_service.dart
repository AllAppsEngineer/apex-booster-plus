import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const _key = 'apex_onboarding_done';
  static const _versionKey = 'apex_onboarding_version';

  /// Current onboarding content version. Bump when the onboarding flow
  /// changes enough that users who already finished an older version
  /// should see it again (see [needsOnboarding]).
  static const currentVersion = 2;

  final SharedPreferences _prefs;

  const OnboardingService(this._prefs);

  bool isDone() => _prefs.getBool(_key) ?? false;

  Future<void> markDone() => _prefs.setBool(_key, true);

  /// Last onboarding version the user has completed. Defaults to 0 for
  /// installs predating versioning (including users who already finished
  /// the pre-v2 boolean-only onboarding).
  int version() => _prefs.getInt(_versionKey) ?? 0;

  /// True when the user has never completed onboarding, or completed an
  /// older version than [currentVersion].
  bool needsOnboarding() => version() < currentVersion;

  /// Persists completion of the current onboarding version. Only call this
  /// from a FIRST_RUN_OR_UPGRADE flow — a REPLAY flow must never call this,
  /// since replay must not alter stored onboarding state.
  Future<void> completeV2() async {
    await _prefs.setBool(_key, true);
    await _prefs.setInt(_versionKey, currentVersion);
  }
}
