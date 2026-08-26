import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apex_booster_plus/core/theme/app_theme.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/core/ui/apex_card_decoration.dart';

void main() {
  testWidgets(
    'ApexCardDecoration.surface in Dark preserves the translucent white border',
    (tester) async {
      late BoxDecoration decoration;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) {
              decoration = ApexCardDecoration.surface(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pump();

      expect(decoration.border, isA<Border>());
      expect(decoration.color, isNull);
    },
  );

  testWidgets(
    'ApexCardDecoration.surface in Light uses cardSurface as a solid fill with a border token',
    (tester) async {
      late BoxDecoration decoration;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              decoration = ApexCardDecoration.surface(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pump();

      expect(decoration.color, ApexThemeColors.light.cardSurface);
      final border = decoration.border as Border;
      expect(border.top.color, ApexThemeColors.light.border);
    },
  );

  testWidgets('Dark elevated() shadow unchanged (regression)', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Builder(builder: (context) { capturedContext = context; return const SizedBox(); }),
    ));
    final deco = ApexCardDecoration.elevated(context: capturedContext);
    final shadows = deco.boxShadow!;
    expect(shadows[0].color, Colors.black.withValues(alpha: 0.65));
    expect(shadows[0].blurRadius, 24);
    expect(shadows[1].color, Colors.black.withValues(alpha: 0.28));
  });

  testWidgets('Light elevated() shadow is short and low-opacity', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Builder(builder: (context) { capturedContext = context; return const SizedBox(); }),
    ));
    final deco = ApexCardDecoration.elevated(context: capturedContext);
    final shadows = deco.boxShadow!;
    expect(shadows[0].blurRadius, lessThan(24));
    expect(shadows[0].color.a, lessThan(Colors.black.withValues(alpha: 0.65).a));
  });

  testWidgets('elevated() with no context falls back to Dark shadow (back-compat)', (tester) async {
    final deco = ApexCardDecoration.elevated();
    expect(deco.boxShadow![0].color, Colors.black.withValues(alpha: 0.65));
  });
}
