import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/features/profile/local_cadastro.dart';
import 'package:workin/features/proposals/models/proposal_model.dart';
import 'package:workin/features/requests/models/request_model.dart';
import 'package:workin/features/requests/screens/provider_requests_screen.dart';
import 'package:workin/features/requests/utils/agrupar_por_dia.dart';

final _dia = DateTime(2026, 10, 11, 9);

final _disponivel = RequestModel(
  id: 'r1',
  titulo: 'Instalar ventilador',
  descricao: 'Ventilador de teto na sala.',
  categoriaId: 'c',
  categoriaNome: 'Elétrica',
  enderecoId: 'e',
  enderecoBairro: 'Centro',
  urgencia: 'MEDIA',
  status: 'ABERTA',
  clienteId: 'u',
  clienteNome: 'Ana',
  criadoEm: _dia,
);

final _proposta = ProposalModel(
  id: 'p1',
  solicitacaoId: 'r9',
  prestadorId: 'me',
  valor: 180,
  prazoDias: 2,
  mensagem: 'Posso fazer',
  status: 'CONTRAPROPOSTA',
  criadoEm: _dia,
  solicitacaoTitulo: 'Trocar chuveiro',
  clienteNome: 'Bruno',
);

Future<void> _montar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/provider/requests',
    routes: [
      GoRoute(
        path: '/provider/requests',
        builder: (_, _) => const ProviderRequestsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => Text('detalhe:${s.pathParameters['id']}'),
          ),
        ],
      ),
      GoRoute(
        path: '/proposals/:id/negotiate',
        builder: (_, s) => Text('negociacao:${s.pathParameters['id']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localCadastroProvider.overrideWith(
          (ref) async =>
              const LocalCadastro(estado: 'SP', cidade: 'Campinas'),
        ),
        providerAvailableRequestsProvider.overrideWith(
          (ref, filtro) async => [_disponivel],
        ),
        providerMyProposalsProvider.overrideWith((ref) async => [_proposta]),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('título, pílulas e disponíveis agrupadas por dia', (
    tester,
  ) async {
    await _montar(tester);
    expect(find.text('Solicitações'), findsOneWidget);
    expect(find.text('Disponíveis'), findsOneWidget);
    expect(find.text('Minhas propostas (1)'), findsOneWidget);
    expect(find.text(rotuloDoDia(_dia)), findsOneWidget);
    expect(find.text('Instalar ventilador'), findsOneWidget);
    expect(find.text('Média'), findsOneWidget);
    expect(find.text('Enviar proposta'), findsOneWidget);
  });

  testWidgets('"Enviar proposta" abre o detalhe da solicitação', (
    tester,
  ) async {
    await _montar(tester);
    await tester.tap(find.text('Enviar proposta'));
    await tester.pumpAndSettle();
    expect(find.text('detalhe:r1'), findsOneWidget);
  });

  testWidgets('minhas propostas: status, valor e ações', (tester) async {
    await _montar(tester);
    await tester.tap(find.text('Minhas propostas (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Trocar chuveiro'), findsOneWidget);
    expect(find.text('Contraproposta do cliente'), findsOneWidget);
    expect(find.textContaining('180,00'), findsOneWidget);
    await tester.tap(find.text('Abrir negociação'));
    await tester.pumpAndSettle();
    expect(find.text('negociacao:p1'), findsOneWidget);
  });

  testWidgets('"Ver detalhes" da proposta abre a solicitação', (tester) async {
    await _montar(tester);
    await tester.tap(find.text('Minhas propostas (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalhes'));
    await tester.pumpAndSettle();
    expect(find.text('detalhe:r9'), findsOneWidget);
  });
}
