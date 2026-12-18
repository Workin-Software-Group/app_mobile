import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/home/widgets/inicio_widgets.dart';

Widget _app(Widget w) => MaterialApp(home: Scaffold(body: w));

Iterable<BoxDecoration> _bordasCircularesDoAvatar() {
  return find
      .byType(DecoratedBox)
      .evaluate()
      .map((el) => (el.widget as DecoratedBox).decoration)
      .whereType<BoxDecoration>()
      .where((d) => d.shape == BoxShape.circle && d.border != null);
}

void main() {
  test('saudação pelo horário', () {
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 6)), 'Bom dia');
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 11, 59)), 'Bom dia');
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 12)), 'Boa tarde');
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 17, 59)), 'Boa tarde');
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 18)), 'Boa noite');
    expect(saudacaoDoHorario(DateTime(2026, 1, 1, 2)), 'Boa noite');
  });

  testWidgets('topo: saudação, linha principal, perfil e notificações', (
    tester,
  ) async {
    final toques = <String>[];
    await tester.pumpWidget(
      _app(
        TopoInicio(
          nome: 'Fabricio Trova',
          linha1: 'Boa noite, Fabricio',
          linha2: 'R. Blair Belão, 172',
          onPerfil: () => toques.add('perfil'),
          onLinha2: () => toques.add('endereco'),
          onNotificacoes: () => toques.add('notificacoes'),
          sino: const SizedBox(width: 20, height: 20),
        ),
      ),
    );
    expect(find.text('Boa noite, Fabricio'), findsOneWidget);
    expect(find.text('R. Blair Belão, 172'), findsOneWidget);
    expect(
      tester.widgetList<WorkinIcon>(find.byType(WorkinIcon)).map((w) => w.icon),
      contains(WorkinIcons.chevronBaixo),
    );
    expect(
      find.descendant(
        of: find.byType(TopoInicio),
        matching: find.byType(AvatarPerfil),
      ),
      findsOneWidget,
    );
    expect(_bordasCircularesDoAvatar(), isEmpty);
    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.tap(find.text('R. Blair Belão, 172'));
    await tester.tap(find.byTooltip('Notificações'));
    expect(find.byTooltip('Agenda'), findsNothing);
    expect(toques, ['perfil', 'endereco', 'notificacoes']);
  });

  testWidgets('topo mostra agenda ao lado do sino', (tester) async {
    final toques = <String>[];
    await tester.pumpWidget(
      _app(
        TopoInicio(
          nome: 'Fabricio Trova',
          linha1: 'Boa noite, Fabricio',
          linha2: 'R. Blair Belão, 172',
          onPerfil: () {},
          onAgenda: () => toques.add('agenda'),
          onNotificacoes: () => toques.add('notificacoes'),
          sino: const SizedBox(width: 20, height: 20),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Agenda'));
    await tester.tap(find.byTooltip('Notificações'));
    expect(toques, ['agenda', 'notificacoes']);
  });

  testWidgets('topo sem ação na linha principal não mostra a seta', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        TopoInicio(
          nome: 'Paula',
          linha1: 'Boa tarde',
          linha2: 'Olá, Paula',
          onPerfil: () {},
          onNotificacoes: () {},
          sino: const SizedBox(),
        ),
      ),
    );
    expect(find.text('Olá, Paula'), findsOneWidget);
    expect(
      tester.widgetList<WorkinIcon>(find.byType(WorkinIcon)).map((w) => w.icon),
      isNot(contains(WorkinIcons.chevronBaixo)),
    );
  });

  testWidgets('título de seção com ação', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        TituloSecao(
          'Categorias',
          acao: 'Ver todas',
          onAcao: () => tocou = true,
        ),
      ),
    );
    expect(find.text('Categorias'), findsOneWidget);
    await tester.tap(find.text('Ver todas'));
    expect(tocou, isTrue);
  });

  testWidgets('faixa de destaque é tocável e mostra o texto', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        FaixaDestaque(
          icone: WorkinIcons.premio,
          texto: 'Workin Premium · oferta especial em breve',
          onTap: () => tocou = true,
        ),
      ),
    );
    await tester.tap(find.text('Workin Premium · oferta especial em breve'));
    expect(tocou, isTrue);
  });

  testWidgets('card de indicador: rótulo, valor e complemento', (tester) async {
    await tester.pumpWidget(
      _app(
        const CardIndicador(
          icone: WorkinIcons.estrela,
          rotulo: 'Nota',
          valor: '4,9',
          complemento: '12 avaliações',
        ),
      ),
    );
    expect(find.text('Nota'), findsOneWidget);
    expect(find.text('4,9'), findsOneWidget);
    expect(find.text('12 avaliações'), findsOneWidget);
  });

  testWidgets('topo e faixa não estouram em tela estreita com fonte grande', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 900),
            textScaler: TextScaler.linear(2.0),
          ),
          child: Scaffold(
            body: Column(
              children: [
                TopoInicio(
                  nome: 'Fabricio Henrique Trova',
                  linha1: 'Boa noite, Fabricio',
                  linha2: 'Rua Blair Belão de Almeida Prado, 172 - Centro',
                  onPerfil: () {},
                  onLinha2: () {},
                  onNotificacoes: () {},
                  sino: const SizedBox(width: 20, height: 20),
                ),
                FaixaDestaque(
                  icone: WorkinIcons.premio,
                  texto: 'Workin Premium · oferta especial em breve',
                  onTap: () {},
                ),
                const Row(
                  children: [
                    Expanded(
                      child: CardIndicador(
                        icone: WorkinIcons.trofeu,
                        rotulo: 'Serviços',
                        valor: '27',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '3 indicadores lado a lado em 320px com fonte 2x não cortam o valor',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(320, 900),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: CardIndicador(
                        icone: WorkinIcons.reparos,
                        rotulo: 'Serviços',
                        valor: '1234',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: CardIndicador(
                        icone: WorkinIcons.estrela,
                        rotulo: 'Nota',
                        valor: '4.9',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: CardIndicador(
                        icone: WorkinIcons.check,
                        rotulo: 'Aceite',
                        valor: '100%',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final v in ['1234', '4.9', '100%']) {
        final p = tester.renderObject<RenderParagraph>(find.text(v));
        expect(p.didExceedMaxLines, isFalse, reason: v);
        expect(
          p.size.width,
          greaterThanOrEqualTo(p.getMaxIntrinsicWidth(1e6) - 0.5),
          reason: v,
        );
      }
    },
  );
}
