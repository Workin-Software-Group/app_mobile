import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/utils/formatters.dart';
import 'package:workin/core/widgets/app_avatar.dart';
import 'package:workin/core/widgets/error_state.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/orders/screens/orders_list_screen.dart';
import 'package:workin/features/requests/models/request_model.dart';
import 'package:workin/features/requests/utils/agrupar_por_dia.dart';
import 'package:workin/features/requests/widgets/solicitacoes_widgets.dart';

void main() {
  final hoje = DateTime.now();
  final ontem = hoje.subtract(const Duration(days: 1));

  OrderModel os(
    String id,
    String status, {
    DateTime? criadoEm,
    String titulo = 'Montagem de móveis',
  }) => OrderModel(
    id: id,
    codigoOs: 'OS-$id',
    status: status,
    valorFinal: 150,
    servicoTitulo: titulo,
    clienteNome: 'Ana Cliente',
    clienteFoto: 'https://example.com/ana.jpg',
    prestadorNome: 'Marcus',
    prestadorFoto: 'https://example.com/marcus.jpg',
    enderecoBairro: 'Centro',
    enderecoCidade: 'Araras',
    criadoEm: criadoEm ?? hoje,
  );

  final order = OrderModel.fromJson({
    'id': 'o1',
    'codigo_os': 'OS-1',
    'status': 'AGENDADO',
    'valor_final': 150.0,
    'servico_titulo': 'Montagem de móveis',
    'prestador': {'id': 'p1', 'nome': 'Marcus', 'foto_perfil': null},
  });

  late List<String> filtrosPedidos;

  Future<void> pump(
    WidgetTester tester, {
    required List<OrderModel> orders,
    bool isProvider = false,
  }) async {
    filtrosPedidos = [];
    final base = isProvider ? '/provider/orders' : '/client/orders';
    final router = GoRouter(
      initialLocation: base,
      routes: [
        GoRoute(
          path: base,
          builder: (_, _) => OrdersListScreen(isProvider: isProvider),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) =>
                  Scaffold(body: Text('Detalhe ${s.pathParameters['id']}')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ordersProvider.overrideWith((ref, filter) async {
            filtrosPedidos.add(filter.status);
            return orders;
          }),
          clientOpenRequestsProvider.overrideWith(
            (ref) async => const <RequestModel>[],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cliente vê as OS carregadas', (tester) async {
    await pump(tester, orders: [order]);

    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Montagem de móveis'), findsOneWidget);
  });

  testWidgets('prestador vê as OS carregadas', (tester) async {
    await pump(tester, orders: [order], isProvider: true);

    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Montagem de móveis'), findsOneWidget);
  });

  testWidgets('cliente sem OS não vê erro', (tester) async {
    await pump(tester, orders: const []);

    expect(find.byType(ErrorState), findsNothing);
  });

  testWidgets('topo com título, pílulas e filtro', (tester) async {
    await pump(tester, orders: [os('1', 'AGENDADO')]);
    expect(find.text('Ordens de serviço'), findsOneWidget);
    for (final p in ['Ativas', 'Concluídas', 'Canceladas']) {
      expect(find.text(p), findsOneWidget);
    }
    expect(find.byType(BotaoFiltroRedondo), findsOneWidget);
    expect(find.byTooltip('Filtrar ordens'), findsOneWidget);
  });

  testWidgets('OS agrupadas por dia de criação', (tester) async {
    await pump(
      tester,
      orders: [
        os('1', 'AGENDADO', titulo: 'Hoje'),
        os('2', 'EM_ANDAMENTO', criadoEm: ontem, titulo: 'Ontem'),
      ],
    );
    final cabecalhos = tester
        .widgetList<CabecalhoDia>(find.byType(CabecalhoDia))
        .map((c) => c.rotulo)
        .toList();
    expect(cabecalhos, [rotuloDoDia(hoje), rotuloDoDia(ontem)]);
  });

  testWidgets('card do cliente: foto e nome do prestador, valor e código', (
    tester,
  ) async {
    await pump(tester, orders: [os('1', 'EM_DISPUTA')]);
    expect(
      find.text('Com Marcus · ${AppFormatters.currency(150)}'),
      findsOneWidget,
    );
    expect(find.text('OS-1'), findsOneWidget);
    expect(find.text('Em disputa'), findsOneWidget);
    expect(find.text('Centro · Araras'), findsOneWidget);
    final fotos = tester
        .widgetList<AppAvatar>(find.byType(AppAvatar))
        .map((a) => a.imageUrl);
    expect(fotos, contains('https://example.com/marcus.jpg'));
  });

  testWidgets('card do prestador mostra o cliente', (tester) async {
    await pump(tester, orders: [os('1', 'AGENDADO')], isProvider: true);
    expect(
      find.text('Com Ana Cliente · ${AppFormatters.currency(150)}'),
      findsOneWidget,
    );
  });

  testWidgets('"Ver detalhes" abre a OS', (tester) async {
    await pump(tester, orders: [os('1', 'AGENDADO')], isProvider: true);
    await tester.tap(find.text('Ver detalhes'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhe 1'), findsOneWidget);
  });

  testWidgets('pílula Concluídas busca as finalizadas', (tester) async {
    await pump(tester, orders: [os('1', 'AGENDADO')]);
    await tester.tap(find.text('Concluídas'));
    await tester.pumpAndSettle();
    expect(filtrosPedidos.last, 'FINALIZADO');
    await tester.tap(find.text('Canceladas'));
    await tester.pumpAndSettle();
    expect(filtrosPedidos.last, 'CANCELADO');
  });

  testWidgets('filtro de status: filtra e oferece "Ver todas"', (tester) async {
    await pump(
      tester,
      orders: [
        os('1', 'AGENDADO', titulo: 'Agendada'),
        os('2', 'EM_ANDAMENTO', titulo: 'Andando'),
      ],
    );
    await tester.tap(find.byTooltip('Filtrar ordens'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Em andamento').last);
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Andando'), findsOneWidget);
    expect(find.text('Agendada'), findsNothing);

    await tester.tap(find.byTooltip('Filtrar ordens'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Em disputa').last);
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma OS nesse status'), findsOneWidget);
    await tester.tap(find.text('Ver todas'));
    await tester.pumpAndSettle();
    expect(find.text('Agendada'), findsOneWidget);
  });

  testWidgets('tela estreita com fonte grande não estoura', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, orders: [os('1', 'AGENDADO'), os('2', 'EM_DISPUTA')]);
    expect(tester.takeException(), isNull);
  });
}
