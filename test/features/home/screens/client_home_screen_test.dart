import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workin/core/widgets/app_avatar.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/services/search_ia_service.dart';
import 'package:workin/features/home/providers/home_provider.dart';
import 'package:workin/features/home/screens/client_home_screen.dart';
import 'package:workin/features/profile/screens/addresses_screen.dart';

import '../../../helpers/fake_voice_dictation.dart';

const professional = ProviderModel(
  id: 'provider-1',
  userId: 'user-1',
  nome: 'Profissional distante',
  fotoPerfil: 'https://example.com/prestador.jpg',
  distanciaKm: 18,
  cidade: 'São Paulo',
  categorias: ['Eletricista'],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GoRouter> mount(
    WidgetTester tester, {
    Future<List<ProviderModel>> Function()? loadProviders,
    AiProviderSearch? aiProviderSearch,
    FakeVoiceDictation? voiceDictation,
    bool ordersFail = false,
  }) async {
    final router = GoRouter(
      initialLocation: '/client',
      routes: [
        GoRoute(
          path: '/client',
          builder: (_, _) => ClientHomeScreen(
            aiProviderSearch: aiProviderSearch,
            voiceDictation: voiceDictation,
          ),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('Perfil aberto')),
        ),
        GoRoute(
          path: '/search',
          builder: (_, state) => Scaffold(
            body: Column(
              children: [
                Text(
                  'Resultado: ${state.uri.queryParameters['q'] ?? state.uri.queryParameters['categoria'] ?? 'todos'}',
                ),
                Text(
                  'Filtros: ${state.uri.queryParameters['filters']}; IA: ${state.uri.queryParameters['ia']}',
                ),
              ],
            ),
          ),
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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeProvidersProvider.overrideWith(
            (_) => loadProviders?.call() ?? Future.value([professional]),
          ),
          homeOrdersProvider.overrideWith((_) async {
            if (ordersFail) throw Exception('internal server details');
            return [];
          }),
          homeProposalsProvider.overrideWith((_) async => []),
          addressesProvider.overrideWith((_) async => []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    return router;
  }

  testWidgets(
    'shows distant providers even when orders fail on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, ordersFail: true);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(find.text('Profissional distante'), findsOneWidget);
      expect(find.text('Mais bem avaliados'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ListView && widget.scrollDirection == Axis.horizontal,
        ),
        findsWidgets,
      );
      expect(find.textContaining('Seu raio'), findsNothing);
      expect(find.byType(Slider), findsNothing);
      expect(find.textContaining('internal server details'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AI search stays on home and preserves reserved characters', (
    tester,
  ) async {
    final router = await mount(
      tester,
      aiProviderSearch: ({required message, required sessionId}) async =>
          SearchIAResult(response: message, sessionId: sessionId),
    );
    await tester.pumpAndSettle();
    const query = 'Pintura & reparos #1';
    await tester.enterText(find.byType(TextField), query);
    await tester.pump(const Duration(seconds: 1));
    expect(router.routeInformationProvider.value.uri.path, '/client');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Workin IA'), findsOneWidget);
    expect(find.widgetWithText(TextField, query), findsOneWidget);
    expect(find.text(query), findsWidgets);
  });

  testWidgets('prestador recomendado pela IA abre o perfil ao toque', (
    tester,
  ) async {
    final router = await mount(
      tester,
      aiProviderSearch: ({required message, required sessionId}) async =>
          SearchIAResult(
            response:
                'Encontrei uma opção adequada.\n- Profissional distante — atende eletricidade.',
            sessionId: sessionId,
            providers: const [professional],
          ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Trocar chuveiro');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Encontrei uma opção adequada.'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppAvatar &&
            widget.imageUrl == 'https://example.com/prestador.jpg',
      ),
      findsWidgets,
    );
    expect(find.text('Ver prestador'), findsWidgets);
    await tester.tap(find.text('Encontrei uma opção adequada.'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil aberto: provider-1'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Ver perfil'), findsOneWidget);
    await tester.tap(find.text('Ver perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil aberto: provider-1'), findsOneWidget);
  });

  testWidgets('category opens search with selected category', (tester) async {
    await mount(tester);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encanador'));
    await tester.pumpAndSettle();
    expect(find.text('Resultado: Encanador'), findsOneWidget);
  });

  testWidgets('restores AI, filters and profile shortcuts', (tester) async {
    final router = await mount(
      tester,
      aiProviderSearch: ({required message, required sessionId}) async =>
          SearchIAResult(
            response: 'Encontrei prestadores para sua pintura.',
            sessionId: sessionId,
          ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Busca com IA'), findsOneWidget);
    expect(find.byTooltip('Buscar com IA'), findsOneWidget);
    expect(find.byTooltip('Ditar busca'), findsOneWidget);
    expect(find.byTooltip('Meu perfil'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Preciso pintar a sala');
    await tester.tap(find.byTooltip('Filtrar prestadores'));
    await tester.pumpAndSettle();
    expect(find.text('Filtros: 1; IA: null'), findsOneWidget);
    expect(find.text('Resultado: Preciso pintar a sala'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Buscar com IA'));
    await tester.pumpAndSettle();
    expect(find.text('Qual serviço você precisa?'), findsOneWidget);
    expect(find.text('Resultado: Preciso pintar a sala'), findsNothing);
    expect(find.text('Workin IA'), findsOneWidget);
    expect(
      find.text('Encontrei prestadores para sua pintura.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil aberto'), findsOneWidget);
  });

  testWidgets('distinguishes loading, empty and failure with retry', (
    tester,
  ) async {
    final pending = Completer<List<ProviderModel>>();
    var calls = 0;
    await mount(
      tester,
      loadProviders: () {
        calls++;
        return calls == 1 ? pending.future : Future.value([professional]);
      },
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('Nenhum prestador'), findsNothing);
    pending.completeError(Exception('private error'));
    await tester.pumpAndSettle();
    final retry = find.textContaining(
      'Não foi possível carregar os prestadores',
    );
    expect(retry, findsOneWidget);
    expect(find.textContaining('private error'), findsNothing);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Profissional distante'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('microphone fills AI search and submits', (tester) async {
    await mount(
      tester,
      voiceDictation: FakeVoiceDictation(
        finalText: 'Preciso de um eletricista',
      ),
      aiProviderSearch: ({required message, required sessionId}) async =>
          SearchIAResult(
            response: 'Encontrei eletricistas.',
            sessionId: sessionId,
          ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ditar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Qual serviço você precisa?'), findsOneWidget);
    expect(find.text('Preciso de um eletricista'), findsOneWidget);
    expect(find.text('Workin IA'), findsOneWidget);
    expect(find.text('Encontrei eletricistas.'), findsOneWidget);
  });

  testWidgets('empty catalog provides a search action', (tester) async {
    await mount(tester, loadProviders: () async => []);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum prestador disponível'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
