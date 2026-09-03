import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/data/services/app_info_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.allappsengineer.apex_booster_plus/apps');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void mockChannel(Future<dynamic> Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  group('getAppVersion', () {
    test('retorna o versionName real quando o canal responde', () async {
      mockChannel((call) async {
        if (call.method == 'getAppVersion') return '1.0.1';
        return null;
      });
      expect(await AppInfoService().getAppVersion(), '1.0.1');
    });

    test('retorna outro versionName sem hardcode', () async {
      mockChannel((call) async {
        if (call.method == 'getAppVersion') return '9.8.7';
        return null;
      });
      expect(await AppInfoService().getAppVersion(), '9.8.7');
    });

    test(
      'retorna null quando o canal lanca PlatformException (sem crash)',
      () async {
        mockChannel((call) async {
          throw PlatformException(code: 'VERSION_ERROR');
        });
        expect(await AppInfoService().getAppVersion(), isNull);
      },
    );

    test('retorna null quando o canal responde com null', () async {
      mockChannel((call) async => null);
      expect(await AppInfoService().getAppVersion(), isNull);
    });
  });
}
