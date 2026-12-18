import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/features/requests/models/request_model.dart';
import 'package:workin/features/requests/screens/requests_list_screen.dart';
import 'package:workin/features/requests/utils/agrupar_por_dia.dart';

RequestModel _req(
  String id,
  String titulo,
  String status,
  DateTime criadoEm, {
  int? propostas,
  String urgencia = 'BAIXA',
  DateTime? dataAtendimento,
  String? horaAtendimento,
}) => RequestModel(
  id: id,
  titulo: titulo,
  descricao: 'Descrição de $titulo',
  categoriaId: 'c',
  categoriaNome: 'Elétrica',
  enderecoId: 'e',
  enderecoBairro: 'Centro',
  enderecoCidade: 'Araras',
  urgencia: urgencia,
  status: status,
  clienteId: 'u',
  criadoEm: criadoEm,
  dataAtendimento: dataAtendimento,
  horaAtendimento: horaAtendimento,
  totalPropostas: propostas,
);

final _d1 = DateTime(2026, 10, 11, 10);
final _d2 = DateTime(2026, 10, 9, 15);

Future<void> _montar(WidgetTester tester, List<RequestModel> lista) async {
  tester.view.physicalSize = const Size(390, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/client/requests',
    routes: [
      GoRoute(
        path: '/client/requests',
        builder: (_, _) => const RequestsListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => Text('detalhe:${s.pathParameters['id']}'),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [clientRequestsProvider.overrideWith((ref) async => lista)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final lista = [
    _req('1', 'Trocar tomadas', 'ABERTA', _d1, propostas: 3, urgencia: 'ALTA'),
    _req('2', 'Pintar muro', 'FECHADA', _d2),
    _req('3', 'Consertar pia', 'CANCELADA', _d2),
  ];

  testWidgets('título, pílulas e "Todas" agrupado por dia', (tester) async {
    await _montar(tester, lista);
    expect(find.text('Solicitações'), findsOneWidget);
    for (final p in ['Todas', 'Abertas', 'Fechadas', 'Canceladas']) {
      expect(find.text(p), findsOneWidget, reason: p);
    }
    expect(find.text(rotuloDoDia(_d1)), findsOneWidget);
    expect(find.text(rotuloDoDia(_d2)), findsOneWidget);
    expect(find.text('Trocar tomadas'), findsOneWidget);
    expect(find.text('Pintar muro'), findsOneWidget);
    expect(find.text('Consertar pia'), findsOneWidget);
    expect(find.byTooltip('Filtrar solicitações'), findsOneWidget);
  });

  testWidgets('pílula "Fechadas" mostra só as fechadas', (tester) async {
    await _montar(tester, lista);
    await tester.tap(find.text('Fechadas'));
    await tester.pumpAndSettle();
    expect(find.text('Pintar muro'), findsOneWidget);
    expect(find.text('Trocar tomadas'), findsNothing);
    expect(find.text('Consertar pia'), findsNothing);
  });

  testWidgets('aberta tem "Ver propostas (3)"; fechada só "Ver detalhes"', (
    tester,
  ) async {
    await _montar(tester, lista);
    expect(find.text('Ver propostas (3)'), findsOneWidget);
    expect(find.text('Ver detalhes'), findsNWidgets(3));
    expect(find.text('Urgente'), findsOneWidget);
    expect(find.text('Recebendo propostas'), findsOneWidget);
    expect(find.text('Fechada'), findsOneWidget);
  });

  testWidgets('"Ver propostas" abre o detalhe da solicitação', (tester) async {
    await _montar(tester, lista);
    await tester.tap(find.text('Ver propostas (3)'));
    await tester.pumpAndSettle();
    expect(find.text('detalhe:1'), findsOneWidget);
  });

  testWidgets('card aberto com data mostra o selo no topo', (tester) async {
    await _montar(tester, [
      _req(
        '4',
        'Instalar ar',
        'ABERTA',
        _d1,
        dataAtendimento: DateTime(2027, 1, 12),
        horaAtendimento: '14:00',
      ),
    ]);
    expect(find.text('12/01 · 14:00'), findsOneWidget);
    expect(find.text(rotuloDoDia(DateTime(2027, 1, 12))), findsOneWidget);
  });

  testWidgets('sem solicitações: estado vazio com "Criar solicitação"', (
    tester,
  ) async {
    await _montar(tester, const []);
    expect(find.text('Criar solicitação'), findsOneWidget);
  });
}
