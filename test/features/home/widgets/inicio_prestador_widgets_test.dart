import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/home/widgets/inicio_prestador_widgets.dart';

Widget _app(Widget w) => MaterialApp(
  home: Scaffold(body: Center(child: w)),
);

void main() {
  testWidgets('avatar abre o perfil', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(AvatarPerfil(nome: 'Carlos Lima', onTap: () => tocou = true)),
    );
    await tester.tap(find.byTooltip('Meu perfil'));
    expect(tocou, isTrue);
    expect(find.byType(AvatarPerfil), findsOneWidget);
    expect(
      find
          .byType(DecoratedBox)
          .evaluate()
          .map((el) => (el.widget as DecoratedBox).decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.shape == BoxShape.circle && d.border != null),
      isEmpty,
    );
  });

  testWidgets('pílula de saldo mostra o texto e abre a carteira', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(PilulaSaldo(texto: 'R\$ 1.240,50', onTap: () => tocou = true)),
    );
    expect(find.text('R\$ 1.240,50'), findsOneWidget);
    expect(find.byTooltip('Abrir carteira'), findsOneWidget);
    await tester.tap(find.text('R\$ 1.240,50'));
    expect(tocou, isTrue);
  });

  testWidgets('pílula estreita diminui o saldo em vez de cortar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 110,
          child: PilulaSaldo(texto: 'R\$ 12.345,67', onTap: () {}),
        ),
      ),
    );
    final paragrafo = tester.renderObject<RenderParagraph>(
      find.text('R\$ 12.345,67'),
    );
    expect(paragrafo.didExceedMaxLines, isFalse);
  });

  testWidgets('atalho em bloco: rótulo, ícone e toque', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 120,
          child: AtalhoBloco(
            icone: WorkinIcons.agenda,
            rotulo: 'Agenda',
            onTap: () => tocou = true,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Agenda'));
    expect(tocou, isTrue);
  });

  testWidgets('banner com e sem ação', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        BannerDestaque(
          titulo: 'Complete sua verificação',
          texto: 'Envie seus documentos.',
          acao: 'Verificar agora',
          onAcao: () => tocou = true,
        ),
      ),
    );
    await tester.tap(find.text('Verificar agora'));
    expect(tocou, isTrue);

    await tester.pumpWidget(
      _app(
        const BannerDestaque(
          titulo: 'Verificação em análise',
          texto: 'Aprovação em até 2 dias úteis',
        ),
      ),
    );
    expect(find.text('Verificação em análise'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('card explorar: textos, botão e toque no card', (tester) async {
    final toques = <String>[];
    await tester.pumpWidget(
      _app(
        CardExplorar(
          icone: WorkinIcons.eletricista,
          etiqueta: 'Elétrica · 2h atrás',
          titulo: 'Instalar ventilador',
          subtitulo: 'Ana Souza · Centro',
          avatar: const SizedBox(key: Key('avatar'), width: 20, height: 20),
          acao: 'Enviar proposta',
          onAcao: () => toques.add('acao'),
          onTap: () => toques.add('card'),
        ),
      ),
    );
    expect(find.text('Elétrica · 2h atrás'), findsOneWidget);
    expect(find.text('Ana Souza · Centro'), findsOneWidget);
    expect(find.byKey(const Key('avatar')), findsOneWidget);
    await tester.tap(find.text('Enviar proposta'));
    await tester.tap(find.text('Instalar ventilador'));
    expect(toques, ['acao', 'card']);
  });

  testWidgets('peças não estouram em tela estreita com fonte grande', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 1600),
            textScaler: TextScaler.linear(2.0),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  Row(
                    children: [
                      AvatarPerfil(nome: 'Carlos', onTap: () {}),
                      const SizedBox(width: 8),
                      const Spacer(),
                      Flexible(
                        flex: 4,
                        child: PilulaSaldo(
                          texto: 'R\$ 12.345,67',
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: 44 + 8 + 44),
                    ],
                  ),
                  Row(
                    children: [
                      for (final r in [
                        'Solicitações',
                        'Agenda',
                        'Perfil profissional',
                      ])
                        Expanded(
                          child: AtalhoBloco(
                            icone: WorkinIcons.agenda,
                            rotulo: r,
                            onTap: () {},
                          ),
                        ),
                    ],
                  ),
                  BannerDestaque(
                    titulo: 'Complete sua verificação',
                    texto: 'Envie seus documentos para receber pagamentos.',
                    acao: 'Verificar agora',
                    onAcao: () {},
                  ),
                  CardExplorar(
                    icone: WorkinIcons.eletricista,
                    etiqueta: 'Elétrica · 2h atrás',
                    titulo: 'Instalar ventilador de teto na sala',
                    subtitulo: 'Ana Souza · Centro · Araras',
                    acao: 'Enviar proposta',
                    onAcao: () {},
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
