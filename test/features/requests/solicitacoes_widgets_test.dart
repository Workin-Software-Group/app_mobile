import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/constants/app_colors.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/requests/widgets/solicitacoes_widgets.dart';

Widget _app(Widget w) => MaterialApp(home: Scaffold(body: w));

void main() {
  testWidgets(
    'pílulas: mostra opções, destaca a selecionada e avisa a escolha',
    (tester) async {
      String? escolhida;
      await tester.pumpWidget(
        _app(
          PilulasFiltro<String>(
            opcoes: const [
              ('', 'Todas'),
              ('ABERTA', 'Abertas'),
              ('FECHADA', 'Fechadas'),
            ],
            selecionada: '',
            onSelecionar: (v) => escolhida = v,
          ),
        ),
      );
      for (final r in ['Todas', 'Abertas', 'Fechadas']) {
        expect(find.text(r), findsOneWidget);
      }
      final todas = tester.widget<Text>(find.text('Todas'));
      final abertas = tester.widget<Text>(find.text('Abertas'));
      expect(todas.style?.color, Colors.white);
      expect(abertas.style?.color, AppColors.primary);
      await tester.tap(find.text('Abertas'));
      expect(escolhida, 'ABERTA');
    },
  );

  testWidgets('pílulas: leitor de tela anuncia a selecionada', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        PilulasFiltro<int>(
          opcoes: const [(0, 'Disponíveis'), (1, 'Minhas propostas')],
          selecionada: 1,
          onSelecionar: (_) {},
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Minhas propostas')),
      matchesSemantics(
        label: 'Minhas propostas',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('botão de filtro redondo: tooltip e ponto quando ativo', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        BotaoFiltroRedondo(
          ativo: true,
          tooltip: 'Filtrar solicitações',
          onPressed: () => tocou = true,
        ),
      ),
    );
    expect(find.byTooltip('Filtrar solicitações'), findsOneWidget);
    expect(find.byKey(const Key('filtro-ativo')), findsOneWidget);
    await tester.tap(find.byTooltip('Filtrar solicitações'));
    expect(tocou, isTrue);

    await tester.pumpWidget(
      _app(BotaoFiltroRedondo(ativo: false, tooltip: 'F', onPressed: () {})),
    );
    expect(find.byKey(const Key('filtro-ativo')), findsNothing);
  });

  test('status da solicitação: texto, cor e ícone', () {
    expect(statusDaSolicitacao('ABERTA').texto, 'Recebendo propostas');
    expect(statusDaSolicitacao('EM_NEGOCIACAO').texto, 'Em negociação');
    expect(statusDaSolicitacao('FECHADA').texto, 'Fechada');
    expect(statusDaSolicitacao('FECHADA').cor, corTextoSucesso);
    expect(statusDaSolicitacao('FECHADA').icone, WorkinIcons.check);
    expect(statusDaSolicitacao('CANCELADA').texto, 'Cancelada');
    expect(statusDaSolicitacao('QUALQUER').texto, 'Recebendo propostas');
  });

  Widget card({
    String urgencia = 'ALTA',
    List<AcaoCard> acoes = const [],
    VoidCallback? onTap,
    String descricao = 'Trocar 3 tomadas e o disjuntor da cozinha.',
  }) => CardSolicitacao(
    icone: WorkinIcons.eletricista,
    titulo: 'Trocar tomadas',
    status: statusDaSolicitacao('ABERTA'),
    descricao: descricao,
    local: 'Centro · Araras',
    urgencia: urgencia,
    acoes: acoes,
    onTap: onTap ?? () {},
  );

  testWidgets('card: título, status, descrição, local e urgência', (
    tester,
  ) async {
    await tester.pumpWidget(_app(card()));
    expect(find.text('Trocar tomadas'), findsOneWidget);
    expect(find.text('Recebendo propostas'), findsOneWidget);
    expect(
      find.text('Trocar 3 tomadas e o disjuntor da cozinha.'),
      findsOneWidget,
    );
    expect(find.text('Centro · Araras'), findsOneWidget);
    expect(find.text('Urgente'), findsOneWidget);
    expect(
      tester.widgetList<WorkinIcon>(find.byType(WorkinIcon)).map((w) => w.icon),
      contains(WorkinIcons.eletricista),
    );
  });

  testWidgets('card: urgência baixa não mostra selo; média mostra "Média"', (
    tester,
  ) async {
    await tester.pumpWidget(_app(card(urgencia: 'BAIXA')));
    expect(find.text('Urgente'), findsNothing);
    expect(find.text('Baixa'), findsNothing);
    await tester.pumpWidget(_app(card(urgencia: 'MEDIA')));
    expect(find.text('Média'), findsOneWidget);
  });

  testWidgets(
    'card: ações no rodapé chamam cada callback; toque no card abre',
    (tester) async {
      final chamadas = <String>[];
      await tester.pumpWidget(
        _app(
          card(
            onTap: () => chamadas.add('card'),
            acoes: [
              AcaoCard('Ver detalhes', () => chamadas.add('detalhes')),
              AcaoCard('Ver propostas (3)', () => chamadas.add('propostas')),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Ver detalhes'));
      await tester.tap(find.text('Ver propostas (3)'));
      await tester.tap(find.text('Trocar tomadas'));
      expect(chamadas, ['detalhes', 'propostas', 'card']);
    },
  );

  testWidgets('card sem ações não mostra o rodapé', (tester) async {
    await tester.pumpWidget(_app(card()));
    expect(find.byKey(const Key('acoes-card')), findsNothing);
  });

  testWidgets('cabeçalho do dia', (tester) async {
    await tester.pumpWidget(_app(const CabecalhoDia('Dom, 11/10/2026')));
    expect(find.text('Dom, 11/10/2026'), findsOneWidget);
  });

  testWidgets('card não estoura em tela estreita com fonte grande', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 1400),
            textScaler: TextScaler.linear(2.0),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: card(
                descricao: 'texto ' * 40,
                acoes: [
                  AcaoCard('Ver detalhes', () {}),
                  AcaoCard('Enviar proposta', () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('cores de texto de status com contraste suficiente (AA) no branco', () {
    // Contraste WCAG contra branco: (1 + 0.05) / (L + 0.05).
    double canal(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    double contraste(Color c) =>
        1.05 /
        (0.2126 * canal(c.r) +
            0.7152 * canal(c.g) +
            0.0722 * canal(c.b) +
            0.05);

    for (final s in ['ABERTA', 'EM_NEGOCIACAO', 'FECHADA', 'CANCELADA']) {
      expect(
        contraste(statusDaSolicitacao(s).cor),
        greaterThanOrEqualTo(4.5),
        reason: s,
      );
    }
    for (final c in [
      corTextoUrgente,
      corTextoMedia,
      corTextoAviso,
      corTextoInfo,
    ]) {
      expect(contraste(c), greaterThanOrEqualTo(4.5), reason: '$c');
    }
  });

  testWidgets('card com avatar no lugar do ícone da categoria', (tester) async {
    await tester.pumpWidget(
      _app(
        CardSolicitacao(
          icone: WorkinIcons.eletricista,
          avatar: const SizedBox(key: Key('avatar'), width: 44, height: 44),
          titulo: 'Trocar tomadas',
          status: statusDaSolicitacao('ABERTA'),
          onTap: () {},
        ),
      ),
    );
    expect(find.byKey(const Key('avatar')), findsOneWidget);
    expect(
      tester.widgetList<WorkinIcon>(find.byType(WorkinIcon)).map((w) => w.icon),
      isNot(contains(WorkinIcons.eletricista)),
    );
  });
}
