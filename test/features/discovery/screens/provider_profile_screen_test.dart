import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/constants/app_theme.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/core/utils/formatters.dart';
import 'package:workin/core/widgets/star_rating.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/screens/provider_profile_screen.dart';
import 'package:workin/features/requests/screens/create_request_screen.dart';

void main() {
  testWidgets('tocar no valor abre solicitação sem erro de renderização', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiClient.reset();
    ApiClient.dio.interceptors.clear();
    ApiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'data': options.path == '/services'
                    ? [
                        {
                          'id': 'servico',
                          'titulo': 'Visita técnica',
                          'descricao': 'Atendimento residencial',
                          'preco_base': 180,
                          'preco_min': 180,
                          'preco_max': 260,
                        },
                      ]
                    : options.path.contains('/reviews')
                    ? {
                        'reviews': [
                          {
                            'nota': 5,
                            'comentario': 'Excelente atendimento',
                            'avaliador': {'nome': 'Ana'},
                          },
                          {
                            'nota': '4',
                            'comentario': 'Bom atendimento',
                            'avaliador': {'nome': 'Bruno'},
                          },
                        ],
                        'summary': {'total': 2, 'media': 4.5},
                      }
                    : options.path.contains('/portfolio')
                    ? [
                        {
                          'id': 'foto-1',
                          'url': 'https://example.invalid/portfolio.jpg',
                        },
                      ]
                    : [],
              },
            ),
          );
        },
      ),
    );
    addTearDown(ApiClient.reset);
    final router = GoRouter(
      initialLocation: '/provider/teste',
      routes: [
        GoRoute(
          path: '/provider/:id',
          builder: (_, _) => const ProviderProfileScreen(providerId: 'teste'),
        ),
        GoRoute(
          path: '/create-request',
          builder: (_, state) => CreateRequestScreen(
            prestadorId: state.uri.queryParameters['prestadorId'],
            prestadorNome: state.uri.queryParameters['prestadorNome'],
            servicoTitulo: state.uri.queryParameters['servicoTitulo'],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          providerPublicProvider('teste').overrideWith(
            (_) async => const ProviderModel(
              id: 'teste',
              userId: 'usuario',
              nome: 'Prestador de teste',
              avaliacao: 4.5,
              totalAvaliacoes: 2,
            ),
          ),
          categoriesProvider.overrideWith(
            (_) async => [
              {'id': 'cat', 'nome': 'Eletricista'},
            ],
          ),
          addressesProvider.overrideWith((_) async => []),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Portfólio'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ampliar foto do portfólio'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Fechar foto'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar foto'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Serviços'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avaliações'));
    await tester.pumpAndSettle();
    expect(find.text('4,5'), findsWidgets);
    expect(find.text('2 avaliações'), findsWidgets);
    expect(find.text('Excelente atendimento'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is StarRating && widget.rating == 4,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Serviços'));
    await tester.pumpAndSettle();
    final priceRange =
        '${AppFormatters.currency(180)} – ${AppFormatters.currency(260)}';
    expect(find.text(priceRange), findsOneWidget);
    await tester.tap(find.text(priceRange));
    await tester.pumpAndSettle();
    expect(find.text('Nova solicitação'), findsOneWidget);
    expect(find.text('Prestador selecionado'), findsOneWidget);
    expect(find.text('Prestador de teste'), findsWidgets);
    expect(find.text('Visita técnica'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('toque na foto abre a capa do perfil', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiClient.reset();
    ApiClient.dio.interceptors.clear();
    ApiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'data': options.path == '/services'
                    ? [
                        {
                          'id': 'servico',
                          'titulo': 'Visita técnica',
                          'preco_base': 180,
                        },
                      ]
                    : [],
              },
            ),
          );
        },
      ),
    );
    addTearDown(ApiClient.reset);
    final router = GoRouter(
      initialLocation: '/provider/teste',
      routes: [
        GoRoute(
          path: '/provider/:id',
          builder: (_, _) => const ProviderProfileScreen(providerId: 'teste'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          providerPublicProvider('teste').overrideWith(
            (_) async => const ProviderModel(
              id: 'teste',
              userId: 'usuario',
              nome: 'Oliver Bennet',
              fotoCapa: 'https://example.invalid/capa.jpg',
              categorias: ['Eletricista'],
              certificados: [
                'Instalação e manutenção de sistemas de refrigeração industrial',
              ],
            ),
          ),
          addressesProvider.overrideWith((_) async => []),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Oliver Bennet'), findsOneWidget);
    expect(find.textContaining('Certificado · Instalação'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.bySemanticsLabel('Ver capa do perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Fechar foto'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar foto'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
