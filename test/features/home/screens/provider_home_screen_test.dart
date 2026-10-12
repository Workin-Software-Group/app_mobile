import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/widgets/app_avatar.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/home/providers/home_provider.dart';
import 'package:workin/features/home/screens/provider_home_screen.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/requests/models/request_model.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';

const _usuarioDeTeste = UserModel(
  id: 'prestador-1',
  nome: 'Paula Prestadora',
  email: 'paula@example.com',
  tipoUsuario: 'PRESTADOR',
  fotoPerfil: 'https://example.com/paula.jpg',
);

ProviderHomeData _dadosHome({List<RequestModel> solicitacoes = const []}) =>
    ProviderHomeData(
      availableRequests: solicitacoes,
      avaliacao: 4.9,
      totalAvaliacoes: 12,
      totalServicos: 18,
      taxaCancelamento: 2,
      tempoRespostaMinutos: 8,
      isAtivo: true,
      kycStatus: 'APROVADO',
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<GoRouter> montar(
    WidgetTester tester, {
    required ProviderHomeData dados,
    List<ScheduleEvent> agenda = const [],
  }) async {
    final router = GoRouter(
      initialLocation: '/provider',
      routes: [
        GoRoute(
          path: '/provider',
          builder: (_, _) => const ProviderHomeScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('Perfil aberto')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(_usuarioDeTeste),
          providerHomeProvider.overrideWith((_) async => dados),
          scheduleOrdersProvider.overrideWith((_, _) async => agenda),
          blocksProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('padroniza cabeçalho e não exibe solicitações fictícias', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await montar(tester, dados: _dadosHome());

    expect(find.text('Olá, Paula'), findsOneWidget);
    expect(find.byTooltip('Meu perfil'), findsOneWidget);
    expect(
      find.text('Nenhuma solicitação em aberto no momento'),
      findsOneWidget,
    );
    expect(find.text('Instalação de chuveiro elétrico'), findsNothing);
    expect(find.text('Carteira'), findsNothing);
    expect(find.text('Chats'), findsNothing);
    expect(find.text('Solicitações'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil aberto'), findsOneWidget);
  });

  testWidgets('usa fotos do perfil e dos solicitantes nos cards', (
    tester,
  ) async {
    final hoje = DateTime.now();
    await montar(
      tester,
      dados: _dadosHome(
        solicitacoes: const [
          RequestModel(
            id: 'solicitacao-1',
            titulo: 'Instalação de luminária',
            descricao: 'Instalar luminária na sala',
            categoriaId: 'categoria-1',
            categoriaNome: 'Elétrica',
            enderecoId: 'endereco-1',
            enderecoBairro: 'Centro',
            urgencia: 'MEDIA',
            status: 'ABERTA',
            clienteId: 'cliente-1',
            clienteNome: 'Ana Cliente',
            clienteFoto: 'https://example.com/ana.jpg',
          ),
          RequestModel(
            id: 'solicitacao-fechada',
            titulo: 'Solicitação encerrada',
            descricao: 'Não deve aparecer na Home',
            categoriaId: 'categoria-1',
            enderecoId: 'endereco-1',
            urgencia: 'MEDIA',
            status: 'FECHADA',
            clienteId: 'cliente-2',
          ),
        ],
      ),
      agenda: [
        ScheduleEvent.fromOrder(
          OrderModel(
            id: 'ordem-1',
            codigoOs: 'OS-1',
            status: 'AGENDADO',
            valorFinal: 150,
            dataAgendada: DateTime(hoje.year, hoje.month, hoje.day, 12),
            clienteNome: 'Bruno Cliente',
            clienteFoto: 'https://example.com/bruno.jpg',
            servicoTitulo: 'Reparo elétrico',
          ),
        ),
      ],
    );

    final fotos = tester
        .widgetList<AppAvatar>(find.byType(AppAvatar))
        .map((avatar) => avatar.imageUrl)
        .toSet();

    expect(
      fotos,
      containsAll(<String?>{
        'https://example.com/paula.jpg',
        'https://example.com/ana.jpg',
      }),
    );
    expect(find.text('Instalação de luminária'), findsOneWidget);
    expect(find.textContaining('Elétrica · Ana Cliente'), findsOneWidget);
    expect(find.text('Reparo elétrico'), findsOneWidget);
    expect(find.text('SOLICITANTE'), findsNothing);
    expect(find.text('Solicitação encerrada'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desempenho em cards com borda, no padrão do Perfil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await montar(tester, dados: _dadosHome());

    expect(find.text('Seu desempenho'), findsOneWidget);
    expect(find.text('Serviços'), findsOneWidget);
    expect(find.text('Nota'), findsOneWidget);
    expect(find.text('Aceite'), findsOneWidget);
    expect(find.text('SERVIÇOS'), findsNothing);
    expect(find.textContaining('✨'), findsNothing);
  });
}
