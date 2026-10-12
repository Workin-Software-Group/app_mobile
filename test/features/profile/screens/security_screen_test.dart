import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/features/profile/screens/security_screen.dart';

void main() {
  testWidgets('"Alterar senha" abre a tela de troca de senha', (tester) async {
    final router = GoRouter(
      initialLocation: '/profile/security',
      routes: [
        GoRoute(
          path: '/profile/security',
          builder: (_, _) => const SecurityScreen(),
        ),
        GoRoute(
          path: '/profile/security/password',
          builder: (_, _) => const Scaffold(body: Text('Tela de senha')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          securityScoreProvider.overrideWith((_) async => 80),
          sessionsProvider.overrideWith(
            (_) async => const [
              SessionModel(
                id: '1',
                device: 'Este dispositivo',
                location: 'Araras',
                timeAgo: 'Agora',
                isCurrent: true,
                deviceType: 'phone',
              ),
            ],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Tela de senha'), findsOneWidget);
  });
}
