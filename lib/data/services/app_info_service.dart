import 'package:flutter/services.dart';

/// Reads the real versionName of the installed package via the existing
/// `/apps` MethodChannel — no new channel, no package_info_plus dependency.
class AppInfoService {
  static const _channel = MethodChannel(
    'com.allappsengineer.apex_booster_plus/apps',
  );

  /// Returns the installed app's real versionName, or null if the native
  /// read fails or the channel is unavailable. Never throws.
  Future<String?> getAppVersion() async {
    try {
      return await _channel.invokeMethod<String>('getAppVersion');
    } catch (_) {
      return null;
    }
  }
}
