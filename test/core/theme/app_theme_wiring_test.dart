import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/app_theme_mode.dart';
import 'package:apex_booster_plus/main.dart';

void main() {
  testWidgets('MaterialApp receives theme, darkTheme and themeMode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    themeModeNotifier.value = AppThemeMode.dark;
    await tester.pumpWidget(const ApexBoosterApp());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, AppTheme.light);
    expect(app.darkTheme, AppTheme.dark);
    expect(app.themeMode, ThemeMode.dark);

    // Drena o Future.delayed da SplashScreen para não deixar Timer pendente.
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();
  });
}
