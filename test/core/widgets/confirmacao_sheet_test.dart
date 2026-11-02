import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/confirmacao_sheet.dart';
import 'package:workin/core/widgets/workin_icon.dart';

Future<bool?> _abrir(WidgetTester tester) async {
  bool? resultado;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              resultado = await mostrarConfirmacao(
                context,
                titulo: 'Tem certeza que deseja sair?',
                mensagem: 'Você vai precisar entrar novamente.',
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return resultado;
}

void main() {
  testWidgets('mostra título, mensagem, X, Confirmar e Cancelar', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.text('Tem certeza que deseja sair?'), findsOneWidget);
    expect(find.text('Você vai precisar entrar novamente.'), findsOneWidget);
    expect(find.text('Confirmar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is WorkinIcon && w.icon == WorkinIcons.fechar,
      ),
      findsOneWidget,
    );
  });

  Future<bool?> escolher(WidgetTester tester, Finder alvo) async {
    bool? resultado;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => resultado = await mostrarConfirmacao(
                context,
                titulo: 'T',
                mensagem: 'M',
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('Confirmar retorna true', (tester) async {
    expect(await escolher(tester, find.text('Confirmar')), isTrue);
  });

  testWidgets('Cancelar retorna false', (tester) async {
    expect(await escolher(tester, find.text('Cancelar')), isFalse);
  });

  testWidgets('X retorna false', (tester) async {
    expect(await escolher(tester, find.byTooltip('Fechar')), isFalse);
  });

  testWidgets('tocar fora da folha retorna false', (tester) async {
    expect(await escolher(tester, find.byType(ModalBarrier).last), isFalse);
  });

  testWidgets('cobre a tela toda, inclusive a barra de navegação do shell', (
    tester,
  ) async {
    // Simula o ShellRoute: navegador interno no corpo e barra fora dele.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (context) => TextButton(
                onPressed: () =>
                    mostrarConfirmacao(context, titulo: 'T', mensagem: 'M'),
                child: const Text('abrir'),
              ),
            ),
          ),
          bottomNavigationBar: const SizedBox(key: Key('barra'), height: 64),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final barra = tester.getRect(find.byKey(const Key('barra')));
    final barreira = tester.getRect(find.byType(ModalBarrier).last);
    expect(barreira.bottom, greaterThanOrEqualTo(barra.bottom));
  });

  testWidgets('botões usam a fonte do tema do app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          textTheme: const TextTheme(
            labelLarge: TextStyle(fontFamily: 'FonteDoApp'),
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  mostrarConfirmacao(context, titulo: 'T', mensagem: 'M'),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    for (final rotulo in ['Confirmar', 'Cancelar']) {
      final p = tester.renderObject<RenderParagraph>(find.text(rotulo));
      expect(p.text.style?.fontFamily, 'FonteDoApp', reason: rotulo);
    }
  });
}
