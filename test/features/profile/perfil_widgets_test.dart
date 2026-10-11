import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/workin_icon.dart';
import 'package:workin/features/profile/utils/proximo_passo.dart';
import 'package:workin/features/profile/widgets/perfil_widgets.dart';

Widget _app(Widget w) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 390, child: w)),
);

bool _temIcone(WidgetTester t, WorkinIcons i) =>
    t.widgetList<WorkinIcon>(find.byType(WorkinIcon)).any((w) => w.icon == i);

void main() {
  testWidgets('cabeçalho mostra nome e tipo de conta e é tocável', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        CabecalhoPerfil(
          nome: 'Fabricio Henrique Trova',
          tipoConta: 'Cliente',
          onTap: () => tocou = true,
        ),
      ),
    );
    expect(find.text('Fabricio Henrique Trova'), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    await tester.tap(find.text('Cliente'));
    expect(tocou, isTrue);
  });

  testWidgets('nome muito longo não estoura o layout', (tester) async {
    await tester.pumpWidget(
      _app(CabecalhoPerfil(nome: 'Maria ' * 20, tipoConta: 'Prestador')),
    );
    expect(tester.takeException(), isNull);
    final texto = tester.widget<Text>(find.textContaining('Maria'));
    expect(texto.maxLines, 2);
    expect(texto.overflow, TextOverflow.ellipsis);
  });

  testWidgets('card de próximo passo: percentual, texto, ação e progresso', (
    tester,
  ) async {
    var tocou = false;
    await tester.pumpWidget(
      _app(
        ProximoPassoCard(
          passo: const ProximoPasso(
            percentual: 60,
            texto: 'Cadastre um endereço',
            rota: '/profile/addresses',
            icone: WorkinIcons.localizacao,
          ),
          onTap: () => tocou = true,
        ),
      ),
    );
    expect(find.text('Perfil 60% completo'), findsOneWidget);
    expect(find.text('Cadastre um endereço'), findsOneWidget);
    expect(find.text('Completar'), findsOneWidget);
    expect(_temIcone(tester, WorkinIcons.localizacao), isTrue);
    final barra = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(barra.value, closeTo(0.6, 0.001));
    await tester.tap(find.text('Completar'));
    expect(tocou, isTrue);
  });

  testWidgets('linha: ícone, título, subtítulo, selo e seta', (tester) async {
    await tester.pumpWidget(
      _app(
        LinhaPerfil(
          icone: WorkinIcons.cadeado,
          titulo: 'Segurança & senha',
          subtitulo: 'Senha nunca foi alterada',
          selo: const SeloPerfil(texto: 'Verificado', cor: Colors.green),
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Segurança & senha'), findsOneWidget);
    expect(find.text('Senha nunca foi alterada'), findsOneWidget);
    expect(find.text('Verificado'), findsOneWidget);
    expect(_temIcone(tester, WorkinIcons.cadeado), isTrue);
    expect(_temIcone(tester, WorkinIcons.chevronDireita), isTrue);
  });

  testWidgets('linha sem seta (Sair) e com trailing (interruptor)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            LinhaPerfil(
              icone: WorkinIcons.sair,
              titulo: 'Sair',
              mostrarSeta: false,
              onTap: () {},
            ),
            LinhaPerfil(
              icone: WorkinIcons.sino,
              titulo: 'Notificações',
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
          ],
        ),
      ),
    );
    expect(_temIcone(tester, WorkinIcons.chevronDireita), isFalse);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('subtítulo longo fica em no máximo 2 linhas', (tester) async {
    await tester.pumpWidget(
      _app(
        LinhaPerfil(
          icone: WorkinIcons.agenda,
          titulo: 'Agenda',
          subtitulo: 'texto ' * 60,
          onTap: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final sub = tester.widget<Text>(find.textContaining('texto'));
    expect(sub.maxLines, 2);
  });

  testWidgets('card não estoura em tela estreita com fonte grande', (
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
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ProximoPassoCard(
                passo: const ProximoPasso(
                  percentual: 80,
                  texto: 'Verifique sua identidade',
                  rota: '/onboarding/kyc',
                  icone: WorkinIcons.documentoVerificado,
                ),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // O título precisa de espaço útil, não uma coluna espremida.
    expect(
      tester.getSize(find.text('Perfil 80% completo')).width,
      greaterThan(120),
    );
  });
}
