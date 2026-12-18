import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workin/core/widgets/app_avatar.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/providers/categorias_catalogo_provider.dart';
import 'package:workin/features/discovery/services/search_ia_service.dart';
import 'package:workin/features/home/providers/home_provider.dart';
import 'package:workin/features/home/screens/client_home_screen.dart';
import 'package:workin/features/home/widgets/inicio_widgets.dart';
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
    Future<List<String>> Function()? loadCategorias,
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
          path: '/client/schedule',
          builder: (_, _) => const Scaffold(body: Text('Agenda aberta')),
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
        GoRoute(
          path: '/ai-recommendations',
          builder: (_, state) => Scaffold(
            body: Text(
              'Indicações: ${(state.extra as List<ProviderModel>).length} '
              'para ${state.uri.queryParameters['q']}',
            ),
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
          addressesProvider.overrideWith(
            (_) async => const [
              AddressModel(
                id: 'end-1',
                apelido: 'Casa',
                logradouro: 'Rua A',
                numero: '10',
                bairro: 'Centro',
                cidade: 'São Paulo',
                estado: 'SP',
                cep: '01001000',
                isPrincipal: true,
              ),
            ],
          ),
          categoriasCatalogoProvider.overrideWith(
            (_) =>
                loadCategorias?.call() ??
                Future.value(const [
                  'Eletricista',
                  'Encanador',
                  'Reformas',
                  'Limpeza',
                  'Pintura',
                  'Mecânico',
                ]),
          ),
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
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(response: message, sessionId: sessionId),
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

    await tester.tap(find.byTooltip('Fechar resposta da IA'));
    await tester.pumpAndSettle();
    expect(find.text('Workin IA'), findsNothing);
    expect(find.widgetWithText(TextField, ''), findsOneWidget);
  });

  testWidgets('prestador recomendado pela IA abre o perfil ao toque', (
    tester,
  ) async {
    await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(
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
      find.text('Profissional distante — atende eletricidade.'),
      findsOneWidget,
    );
    expect(find.textContaining('Serviço de eletricista'), findsNothing);
    expect(find.text('Ver prestador'), findsNothing);
    expect(find.text('Profissional distante'), findsOneWidget);
    final resultados = find.byKey(const ValueKey('ai-provider-results'));
    expect(tester.getSize(resultados).width, greaterThan(200));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppAvatar &&
            widget.imageUrl == 'https://example.com/prestador.jpg',
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('ai-provider-results')),
        matching: find.byType(AppAvatar),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perfil aberto: provider-1'), findsOneWidget);
  });

  testWidgets('IA mostra cidade e certificado do prestador', (tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final many = List<ProviderModel>.generate(
      12,
      (index) => ProviderModel(
        id: 'provider-$index',
        userId: 'user-$index',
        nome: 'Prestador ${index + 1}',
        fotoPerfil: 'https://example.com/p$index.jpg',
        distanciaKm: index.toDouble(),
        cidade: 'São Paulo',
        estado: 'SP',
        categorias: const ['Eletricista'],
        certificados: index == 0 ? const ['Eletricista'] : const [],
      ),
    );

    await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(
            response: 'Encontrei várias opções.',
            sessionId: sessionId,
            providers: many,
          ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Eletricista');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Encontrei várias opções.'), findsOneWidget);
    expect(find.textContaining('Serviço de'), findsNothing);
    final resultados = find.byKey(const ValueKey('ai-provider-results'));
    final lista = tester.widget<ListView>(
      find.descendant(of: resultados, matching: find.byType(ListView)),
    );
    expect(lista.scrollDirection, Axis.horizontal);
    expect(tester.getSize(resultados).width, greaterThan(200));
    expect(
      find.descendant(of: resultados, matching: find.text('Prestador 1')),
      findsOneWidget,
    );
    expect(find.text('São Paulo · SP'), findsWidgets);
    expect(find.text('Certificado em Eletricista'), findsOneWidget);
    expect(find.text('Sem certificado'), findsWidgets);
    expect(find.text('Prestador 12'), findsNothing);
    expect(find.textContaining('Ver mais'), findsNothing);

    final listaFinder = find.descendant(
      of: resultados,
      matching: find.byType(Scrollable),
    );
    final ultimo = find.text('Prestador 12');
    await tester.scrollUntilVisible(ultimo, 240, scrollable: listaFinder);
    await tester.pumpAndSettle();
    expect(ultimo, findsOneWidget);
    await tester.tap(ultimo);
    await tester.pumpAndSettle();
    expect(find.text('Perfil aberto: provider-11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prestador da IA sem id não abre perfil', (tester) async {
    final router = await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(
            response: 'Encontrei uma opção.',
            sessionId: sessionId,
            providers: const [
              ProviderModel(id: '', userId: 'user-x', nome: 'Sem cadastro'),
            ],
          ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Chuveiro');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sem cadastro'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/client');
    expect(tester.takeException(), isNull);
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

  testWidgets(
    'Mais abre seleção só com categorias que ainda não estão na grade',
    (tester) async {
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await mount(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Mais categorias'));
      await tester.pumpAndSettle();

      expect(find.text('Mais categorias'), findsWidgets);
      expect(
        find.byKey(const ValueKey('mais-categorias:Pintura|Mecânico')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('mais-categoria-Pintura')), findsOneWidget);
      expect(find.byKey(const Key('mais-categoria-Mecânico')), findsOneWidget);
      expect(find.byKey(const Key('mais-categoria-Eletricista')), findsNothing);

      await tester.tap(find.byKey(const Key('mais-categoria-Mecânico')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
      expect(find.text('Resultado: Mecânico'), findsOneWidget);
    },
  );

  testWidgets('Mais mostra erro e permite tentar de novo', (tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(
      tester,
      loadCategorias: () async => throw Exception('falha de rede'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Mais categorias'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível carregar as categorias.'),
      findsOneWidget,
    );
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('restores AI, filters and profile shortcuts', (tester) async {
    final router = await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(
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
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) async => SearchIAResult(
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

  testWidgets('busca com IA mostra o processamento até a resposta', (
    tester,
  ) async {
    final pending = Completer<SearchIAResult>();
    await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) => pending.future,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'chuveiro desarmando');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    expect(find.text('Qual serviço você precisa?'), findsOneWidget);
    expect(find.text('Entendendo seu pedido'), findsOneWidget);
    expect(find.text('Isso leva poucos segundos.'), findsOneWidget);
    expect(find.text('Identificando a categoria'), findsOneWidget);
    expect(find.text('Buscando profissionais disponíveis'), findsOneWidget);
    expect(find.text('Ordenando por avaliação e distância'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.textContaining('Categoria identificada'), findsNothing);

    pending.complete(
      const SearchIAResult(
        response: 'Encontrei eletricistas.',
        sessionId: 'sessao',
      ),
    );
    await tester.pump();

    expect(find.text('Entendendo seu pedido'), findsNothing);
    expect(find.text('Workin IA'), findsOneWidget);
    expect(find.text('Encontrei eletricistas.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelar a busca com IA ignora a resposta tardia', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pending = Completer<SearchIAResult>();
    await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) => pending.future,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Trocar chuveiro');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pump();
    expect(find.text('Entendendo seu pedido'), findsNothing);
    expect(find.text('Workin IA'), findsNothing);

    pending.complete(
      const SearchIAResult(response: 'Resposta tardia.', sessionId: 'sessao'),
    );
    await tester.pump();
    expect(find.text('Resposta tardia.'), findsNothing);
    expect(find.text('Workin IA'), findsNothing);
  });

  testWidgets('busca com IA permanece na home enquanto carrega', (
    tester,
  ) async {
    final pending = Completer<SearchIAResult>();
    final router = await mount(
      tester,
      aiProviderSearch:
          ({
            required message,
            required sessionId,
            String? estado,
            String? cidade,
          }) => pending.future,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'chuveiro desarmando');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(seconds: 8));

    expect(find.text('Qual serviço você precisa?'), findsOneWidget);
    expect(find.text('Entendendo seu pedido'), findsOneWidget);
    expect(find.text('Resultado: chuveiro desarmando'), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, '/client');
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty catalog provides a search action', (tester) async {
    await mount(tester, loadProviders: () async => []);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum prestador disponível'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('início no padrão do Perfil: topo claro e grade', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(tester);
    await tester.pumpAndSettle();

    expect(find.text('Centro · São Paulo'), findsOneWidget);
    expect(find.byType(AvatarPerfil), findsOneWidget);
    expect(find.textContaining('✨'), findsNothing);
    expect(find.text('Seja Premium'), findsNothing);
    expect(find.text('Mais'), findsOneWidget);
    // Grade: categorias visíveis (configuração da plataforma) + "Mais",
    // todas na mesma linha.
    final tiles = find.descendant(
      of: find.byKey(const Key('grade-categorias')),
      matching: find.byType(Tooltip),
    );
    final topos = tester
        .widgetList<Tooltip>(tiles)
        .map((t) => tester.getRect(find.byWidget(t)).top)
        .toSet();
    expect(tester.widgetList(tiles).length, greaterThanOrEqualTo(2));
    expect(topos, hasLength(1), reason: 'tudo numa linha só');
    expect(find.bySemanticsLabel('Mais categorias'), findsOneWidget);
    expect(find.text('Workin Premium · oferta especial em breve'), findsNothing);
  });

  testWidgets('agenda fica no topo ao lado do sino, não no meio da home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(tester);
    await tester.pumpAndSettle();
    expect(find.text('Minha agenda'), findsNothing);
    expect(find.byTooltip('Agenda'), findsOneWidget);
    await tester.tap(find.byTooltip('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Agenda aberta'), findsOneWidget);
  });
}
