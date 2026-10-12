import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/features/profile/screens/security_screen.dart';

Future<void> _montar(
  WidgetTester tester, {
  required List<SessionModel> sessoes,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/security',
    routes: [
      GoRoute(path: '/security', builder: (_, _) => const SecurityScreen()),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        securityScoreProvider.overrideWith((ref) async => 80.0),
        sessionsProvider.overrideWith((ref) async => sessoes),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem sessões, a tela monta e esconde o bloco de sessões', (
    tester,
  ) async {
    await _montar(tester, sessoes: const []);
    expect(tester.takeException(), isNull);
    expect(find.text('Segurança'), findsOneWidget);
    expect(find.text('Alterar senha'), findsOneWidget);
    expect(find.text('SESSÕES ATIVAS'), findsNothing);
  });

  testWidgets('com sessões, lista o bloco de sessões ativas', (tester) async {
    await _montar(
      tester,
      sessoes: const [
        SessionModel(
          id: '1',
          device: 'Pixel 8',
          location: 'São Paulo, SP',
          timeAgo: 'Agora',
          isCurrent: true,
          deviceType: 'phone',
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('SESSÕES ATIVAS'), findsOneWidget);
    expect(find.text('Pixel 8'), findsOneWidget);
  });
}
