import 'package:flutter/material.dart';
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
}
