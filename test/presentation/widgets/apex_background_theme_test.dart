import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';

Widget _wrap(ThemeData theme) => MaterialApp(
  theme: theme,
  home: const Scaffold(body: ApexBackground(child: SizedBox.shrink())),
);

RadialGradient _gradientOf(WidgetTester tester) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(ApexBackground),
          matching: find.byType(Container),
        )
        .first,
  );
  return (container.decoration as BoxDecoration).gradient as RadialGradient;
}

void main() {
  testWidgets('ApexBackground renders in Dark without exception', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexBackground), findsOneWidget);
  });

  testWidgets('ApexBackground renders in Light without exception', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(ApexBackground), findsOneWidget);
  });

  testWidgets('ApexBackground Dark gradient matches the approved dark values', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.dark));
    await tester.pump();
    expect(_gradientOf(tester).colors, const [
      Color(0xFF0A1A0F),
      Color(0xFF070707),
      Color(0xFF050505),
    ]);
  });

  testWidgets('ApexBackground Light gradient is not the dark gradient', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(AppTheme.light));
    await tester.pump();
    expect(
      _gradientOf(tester).colors,
      isNot(
        equals(const [Color(0xFF0A1A0F), Color(0xFF070707), Color(0xFF050505)]),
      ),
    );
  });
}
