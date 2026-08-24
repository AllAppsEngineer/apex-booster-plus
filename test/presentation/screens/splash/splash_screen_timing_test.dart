import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/presentation/screens/splash/splash_screen.dart';

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const Scaffold(body: Text('WELCOME_STUB')),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: Text('HOME_STUB')),
      ),
    ],
  );
}

void main() {
  tearDown(() {
    languageNotifier.value = AppLanguage.ptBr;
  });

  testWidgets(
      'nao navega imediatamente apos o primeiro frame (antes do tempo minimo)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MaterialApp.router(routerConfig: _buildRouter()));

    // Logo apos o primeiro frame, nenhuma navegacao deve ter ocorrido ainda.
    expect(find.text('WELCOME_STUB'), findsNothing);
    expect(find.text('HOME_STUB'), findsNothing);
    expect(find.text('APEX BOOSTER+'), findsOneWidget);

    // Drena o timer pendente para nao vazar para o proximo teste.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'permanece na splash pouco antes do tempo minimo e navega logo depois',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MaterialApp.router(routerConfig: _buildRouter()));

    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('WELCOME_STUB'), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME_STUB'), findsOneWidget);
  });

  testWidgets('nao navega novamente apos a navegacao inicial ter ocorrido',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MaterialApp.router(routerConfig: _buildRouter()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(find.text('WELCOME_STUB'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    expect(find.text('WELCOME_STUB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'dispose antes do fim do tempo minimo nao gera navegacao invalida nem excecao',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MaterialApp.router(routerConfig: _buildRouter()));
    await tester.pump(const Duration(milliseconds: 400));

    // Remove a SplashScreen da arvore antes do timer minimo completar.
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('OTHER'))));

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('OTHER'), findsOneWidget);
  });
}
