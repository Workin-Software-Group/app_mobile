import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/screens/ai_recommendations_screen.dart';

void main() {
  final providers = List<ProviderModel>.generate(
    6,
    (index) => ProviderModel(
      id: 'provider-$index',
      userId: 'user-$index',
      nome: 'Prestador ${index + 1}',
      categorias: const ['Eletricista'],
    ),
  );

  Future<void> mount(WidgetTester tester, List<ProviderModel> lista) async {
    final router = GoRouter(
      initialLocation: '/ai-recommendations',
      routes: [
        GoRoute(
          path: '/ai-recommendations',
          builder: (_, _) =>
              AiRecommendationsScreen(providers: lista, query: 'Eletricista'),
        ),
        GoRoute(
          path: '/providers/:id',
          builder: (_, state) => Scaffold(
            body: Text('Perfil aberto: ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('lista todas as indicações e abre o perfil ao toque', (
    tester,
  ) async {
    await mount(tester, providers);

    expect(find.text('Indicações da IA'), findsOneWidget);
    expect(find.text('Eletricista'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Prestador 6'), 200);
    await tester.ensureVisible(find.text('Prestador 6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prestador 6'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil aberto: provider-5'), findsOneWidget);
  });

  testWidgets('mostra estado vazio sem indicações', (tester) async {
    await mount(tester, const []);

    expect(
      find.text('Nenhuma indicação disponível. Faça uma nova busca na IA.'),
      findsOneWidget,
    );
  });
}
