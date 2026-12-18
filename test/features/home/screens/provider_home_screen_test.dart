import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/utils/formatters.dart';
import 'package:workin/core/widgets/app_avatar.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/auth/models/user_model.dart';
import 'package:workin/features/auth/providers/auth_provider.dart';
import 'package:workin/features/home/providers/home_provider.dart';
import 'package:workin/features/home/screens/provider_home_screen.dart';
import 'package:workin/features/home/widgets/inicio_prestador_widgets.dart';
import 'package:workin/features/home/widgets/inicio_widgets.dart';
import 'package:workin/features/notifications/widgets/notification_bell_icon.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/requests/models/request_model.dart';
import 'package:workin/features/schedule/models/schedule_event.dart';
import 'package:workin/features/schedule/providers/schedule_provider.dart';
import 'package:workin/features/wallet/models/wallet_model.dart';
import 'package:workin/features/wallet/wallet_providers.dart';

const _usuarioDeTeste = UserModel(
  id: 'prestador-1',
  nome: 'Paula Prestadora',
  email: 'paula@example.com',
  tipoUsuario: 'PRESTADOR',
  fotoPerfil: 'https://example.com/paula.jpg',
);

ProviderHomeData _dadosHome({
  List<RequestModel> solicitacoes = const [],
  String kycStatus = 'APROVADO',
  int? servicosConcluidos = 18,
  double? taxaAceite = 98,
}) => ProviderHomeData(
  availableRequests: solicitacoes,
  avaliacao: 4.9,
  totalAvaliacoes: 12,
  servicosConcluidos: servicosConcluidos,
  taxaAceite: taxaAceite,
  isAtivo: true,
  kycStatus: kycStatus,
);

RequestModel _solicitacao(int i) => RequestModel(
  id: 'solicitacao-$i',
  titulo: 'Pedido $i',
  descricao: 'Descrição $i',
  categoriaId: 'categoria-1',
  categoriaNome: 'Elétrica',
  enderecoId: 'endereco-1',
  enderecoBairro: 'Centro',
  urgencia: 'MEDIA',
  status: 'ABERTA',
  clienteId: 'cliente-$i',
  clienteNome: 'Cliente $i',
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<GoRouter> montar(
    WidgetTester tester, {
    required ProviderHomeData dados,
    List<ScheduleEvent> agenda = const [],
    Future<WalletModel> Function()? carteira,
  }) async {
    Widget pagina(String texto) => Scaffold(body: Text(texto));
    final router = GoRouter(
      initialLocation: '/provider',
      routes: [
        GoRoute(
          path: '/provider',
          builder: (_, _) => const ProviderHomeScreen(),
        ),
        // Perfil do cliente: o prestador nunca deve cair aqui.
        GoRoute(
          path: '/profile',
          builder: (_, _) => pagina('Perfil de cliente'),
        ),
        GoRoute(
          path: '/provider/profile',
          builder: (_, _) => pagina('Perfil aberto'),
        ),
        GoRoute(path: '/wallet', builder: (_, _) => pagina('Carteira aberta')),
        GoRoute(
          path: '/notifications',
          builder: (_, _) => pagina('Notificações abertas'),
        ),
        GoRoute(
          path: '/provider/requests',
          builder: (_, _) => pagina('Solicitações abertas'),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => pagina('Detalhe ${s.pathParameters['id']}'),
            ),
          ],
        ),
        GoRoute(
          path: '/provider/schedule',
          builder: (_, _) => pagina('Agenda aberta'),
        ),
        GoRoute(
          path: '/provider/professional-profile',
          builder: (_, _) => pagina('Perfil profissional aberto'),
          routes: [
            GoRoute(
              path: 'reviews',
              builder: (_, _) => pagina('Avaliações abertas'),
            ),
          ],
        ),
        GoRoute(
          path: '/onboarding/kyc',
          builder: (_, _) => pagina('Verificação aberta'),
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
          personalEventsProvider.overrideWith((_) async => const []),
          unreadNotificationsProvider.overrideWith((_) async => 0),
          walletProvider.overrideWith(
            (_) =>
                carteira?.call() ??
                Future.value(
                  const WalletModel(saldo: 1240.5, saldoBloqueado: 0),
                ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  void telaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
    expect(find.byType(AvatarPerfil), findsOneWidget);
    expect(
      find.text('Nenhuma solicitação em aberto no momento'),
      findsOneWidget,
    );
    expect(find.text('Instalação de chuveiro elétrico'), findsNothing);
    expect(find.text('Chats'), findsNothing);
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
    expect(find.textContaining('Elétrica'), findsOneWidget);
    expect(find.text('Ana Cliente · Centro'), findsOneWidget);
    expect(find.text('Reparo elétrico'), findsOneWidget);
    expect(find.text('SOLICITANTE'), findsNothing);
    expect(find.text('Solicitação encerrada'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('indicadores com relevo e atalhos cinza centralizados', (
    tester,
  ) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome());

    expect(find.text('Seu desempenho'), findsOneWidget);
    expect(find.text('Atalhos'), findsOneWidget);
    expect(find.text('Serviços'), findsOneWidget);
    expect(find.text('Nota'), findsOneWidget);
    expect(find.text('Aceite'), findsOneWidget);
    expect(find.text('SERVIÇOS'), findsNothing);
    expect(find.textContaining('✨'), findsNothing);
    expect(tester.getTopLeft(find.text('Seu desempenho')).dx, 16);
    expect(tester.getTopLeft(find.text('Atalhos')).dx, 16);

    final indicadores = find.byType(CardIndicador);
    expect(indicadores, findsNWidgets(3));
    expect(
      find.descendant(of: indicadores, matching: find.byType(InkWell)),
      findsNothing,
    );
    final decoracoes = tester
        .widgetList<DecoratedBox>(
          find.descendant(of: indicadores, matching: find.byType(DecoratedBox)),
        )
        .map((caixa) => caixa.decoration)
        .whereType<BoxDecoration>();
    expect(decoracoes.where((decoracao) => decoracao.border != null), isEmpty);
    expect(
      decoracoes.where((decoracao) => decoracao.boxShadow?.isNotEmpty == true),
      hasLength(3),
    );
    for (final (i, valor) in ['18', '4,9', '98%'].indexed) {
      final indicador = indicadores.at(i);
      final numero = find.descendant(of: indicador, matching: find.text(valor));
      expect(tester.getCenter(numero).dx, tester.getCenter(indicador).dx);
    }

    final atalhos = find.byType(AtalhoBloco);
    expect(atalhos, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      final atalho = atalhos.at(i);
      final icone = find.descendant(
        of: atalho,
        matching: find.byType(WorkinIcon),
      );
      final fundo = find.descendant(of: atalho, matching: find.byType(Ink));
      expect(tester.getSize(fundo), const Size.square(60));
      expect(
        (tester.widget<Ink>(fundo).decoration as BoxDecoration).color,
        AppColors.surfaceVariant,
      );
      expect(tester.widget<WorkinIcon>(icone).color, AppColors.textPrimary);
      expect(tester.widget<WorkinIcon>(icone).size, 30);
      expect(tester.getCenter(icone).dx, tester.getCenter(atalho).dx);
      expect(tester.getCenter(icone), tester.getCenter(fundo));
    }
    final esquerda = tester.getTopLeft(atalhos.first).dx;
    final direita = tester.getTopRight(atalhos.last).dx;
    expect((esquerda + direita) / 2, 195);
    expect(tester.getTopLeft(atalhos.first).dx, greaterThan(16));
    final avaliacoes = find.widgetWithText(AtalhoBloco, 'Avaliações');
    final estrela = find.descendant(
      of: avaliacoes,
      matching: find.byType(WorkinIcon),
    );
    expect(tester.widget<WorkinIcon>(estrela).icon, WorkinIcons.estrelaVazia);
  });

  testWidgets('aceite apresenta a falta de decisões sem inventar uma taxa', (
    tester,
  ) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome(taxaAceite: null));
    final aceite = find.widgetWithText(CardIndicador, 'Aceite');
    expect(
      find.descendant(of: aceite, matching: find.text('–')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: aceite, matching: find.text('sem decisões')),
      findsOneWidget,
    );
  });

  testWidgets('mostra a indisponibilidade quando a API não tem desempenho', (
    tester,
  ) async {
    telaAlta(tester);
    await montar(
      tester,
      dados: _dadosHome(servicosConcluidos: null, taxaAceite: null),
    );
    expect(find.text('indisponível'), findsNWidgets(2));
    expect(find.text('sem decisões'), findsNothing);
  });

  testWidgets('saldo da carteira no topo abre a carteira', (tester) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome());

    final saldo = AppFormatters.currency(1240.5);
    expect(find.text(saldo), findsOneWidget);
    await tester.tap(find.text(saldo));
    await tester.pumpAndSettle();
    expect(find.text('Carteira aberta'), findsOneWidget);
  });

  testWidgets('sem saldo carregado mostra "Carteira"', (tester) async {
    telaAlta(tester);
    await montar(
      tester,
      dados: _dadosHome(),
      carteira: () => Future.error(Exception('falhou')),
    );
    expect(find.widgetWithText(PilulaSaldo, 'Carteira'), findsOneWidget);
  });

  testWidgets('olho esconde e mostra saldo e números', (tester) async {
    // Só nos cards: a agenda também mostra números de dias (ex.: "18").
    Finder noDesempenho(String t) =>
        find.descendant(of: find.byType(CardIndicador), matching: find.text(t));
    telaAlta(tester);
    await montar(tester, dados: _dadosHome());

    final saldo = AppFormatters.currency(1240.5);
    expect(noDesempenho('18'), findsOneWidget);
    expect(find.text('4,9'), findsOneWidget);

    await tester.tap(find.byTooltip('Ocultar valores'));
    await tester.pump();
    expect(find.text(saldo), findsNothing);
    expect(find.text('R\$ ••••'), findsOneWidget);
    expect(noDesempenho('18'), findsNothing);
    expect(find.text('4,9'), findsNothing);
    expect(find.text('98%'), findsNothing);
    expect(find.textContaining('avaliações'), findsNothing);
    expect(find.text('das propostas decididas'), findsNothing);

    await tester.tap(find.byTooltip('Mostrar valores'));
    await tester.pump();
    expect(find.text(saldo), findsOneWidget);
    expect(noDesempenho('18'), findsOneWidget);
  });

  testWidgets('sino abre as notificações', (tester) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome());
    await tester.tap(find.byTooltip('Notificações'));
    await tester.pumpAndSettle();
    expect(find.text('Notificações abertas'), findsOneWidget);
  });

  for (final (atalho, destino) in [
    ('Solicitações', 'Solicitações abertas'),
    ('Agenda', 'Agenda aberta'),
    ('Perfil profissional', 'Perfil profissional aberto'),
    ('Avaliações', 'Avaliações abertas'),
  ]) {
    testWidgets('atalho $atalho abre a tela certa', (tester) async {
      telaAlta(tester);
      await montar(tester, dados: _dadosHome());
      await tester.tap(find.widgetWithText(AtalhoBloco, atalho));
      await tester.pumpAndSettle();
      expect(find.text(destino), findsOneWidget);
    });
  }

  testWidgets('banner de verificação pendente de envio leva ao KYC', (
    tester,
  ) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome(kycStatus: 'NAO_ENVIADO'));
    expect(find.text('Complete sua verificação'), findsOneWidget);
    await tester.tap(find.text('Verificar agora'));
    await tester.pumpAndSettle();
    expect(find.text('Verificação aberta'), findsOneWidget);
  });

  testWidgets('verificação em análise não tem botão', (tester) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome(kycStatus: 'PENDENTE'));
    expect(find.text('Verificação em análise'), findsOneWidget);
    expect(find.text('Verificar agora'), findsNothing);
  });

  testWidgets('verificação aprovada não mostra banner', (tester) async {
    telaAlta(tester);
    await montar(tester, dados: _dadosHome());
    expect(find.byType(BannerDestaque), findsNothing);
  });

  testWidgets('solicitações em carrossel: até 6, com "Enviar proposta"', (
    tester,
  ) async {
    telaAlta(tester);
    await montar(
      tester,
      dados: _dadosHome(
        solicitacoes: [for (var i = 1; i <= 6; i++) _solicitacao(i)],
      ),
    );

    expect(
      find.text('Pedidos perto de você esperando proposta'),
      findsOneWidget,
    );
    expect(find.byType(CardExplorar), findsNWidgets(6));
    expect(
      tester
          .widget<Scrollable>(
            find
                .descendant(
                  of: find.byKey(const Key('carrossel-solicitacoes')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .axisDirection,
      AxisDirection.right,
    );

    await tester.tap(find.text('Enviar proposta').first);
    await tester.pumpAndSettle();
    expect(find.text('Detalhe solicitacao-1'), findsOneWidget);
  });

  testWidgets('card mostra a urgência alta', (tester) async {
    telaAlta(tester);
    final urgente = RequestModel(
      id: 'u',
      titulo: 'Cano estourado',
      descricao: '',
      categoriaId: 'c',
      categoriaNome: 'Encanador',
      enderecoId: 'e',
      urgencia: 'ALTA',
      status: 'ABERTA',
      clienteId: 'x',
    );
    await montar(
      tester,
      dados: _dadosHome(solicitacoes: [urgente, _solicitacao(2)]),
    );
    expect(
      find.descendant(
        of: find.byType(CardExplorar),
        matching: find.textContaining('Urgente'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tela estreita com fonte grande não estoura', (tester) async {
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await montar(
      tester,
      dados: _dadosHome(
        kycStatus: 'NAO_ENVIADO',
        solicitacoes: [for (var i = 1; i <= 3; i++) _solicitacao(i)],
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
