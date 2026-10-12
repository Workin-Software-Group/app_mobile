import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/profile/screens/alterar_senha_screen.dart';

void main() {
  late List<Object?> enviados;

  /// [resposta] decide o que o PATCH devolve (null = sucesso).
  Future<void> montar(
    WidgetTester tester, {
    Response<dynamic> Function(RequestOptions o)? erro,
    Future<void>? segurar,
  }) async {
    enviados = [];
    ApiClient.reset();
    addTearDown(ApiClient.reset);
    ApiClient.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) async {
            if (o.method != 'PATCH') {
              h.reject(DioException(requestOptions: o));
              return;
            }
            enviados.add(o.data);
            if (segurar != null) await segurar;
            final r = erro?.call(o);
            if (r == null) {
              h.resolve(Response(requestOptions: o, statusCode: 200));
            } else {
              h.reject(
                DioException(
                  requestOptions: o,
                  response: r,
                  type: DioExceptionType.badResponse,
                ),
              );
            }
          },
        ),
      );
    final router = GoRouter(
      initialLocation: '/seg',
      routes: [
        GoRoute(
          path: '/seg',
          builder: (_, _) => const Scaffold(body: Text('Segurança')),
          routes: [
            GoRoute(
              path: 'senha',
              builder: (_, _) => const AlterarSenhaScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    router.push('/seg/senha');
    await tester.pumpAndSettle();
  }

  ElevatedButton botao(WidgetTester tester) =>
      tester.widget<ElevatedButton>(find.byType(ElevatedButton));

  Future<void> irParaEtapa2(
    WidgetTester tester, {
    String atual = 'antiga123',
  }) async {
    await tester.enterText(find.byType(TextField), atual);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
  }

  testWidgets('etapa 1: título, botão só habilita com senha', (tester) async {
    await montar(tester);
    expect(find.text('Digite sua senha atual'), findsOneWidget);
    expect(
      find.text(
        'Por segurança, digite a senha que você usa para entrar no Workin',
      ),
      findsOneWidget,
    );
    expect(botao(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'antiga123');
    await tester.pump();
    expect(botao(tester).onPressed, isNotNull);
  });

  testWidgets('olho mostra e esconde a senha', (tester) async {
    await montar(tester);
    bool oculta() =>
        tester.widget<EditableText>(find.byType(EditableText)).obscureText;
    expect(oculta(), isTrue);
    await tester.tap(find.byTooltip('Mostrar senha'));
    await tester.pump();
    expect(oculta(), isFalse);
    await tester.tap(find.byTooltip('Ocultar senha'));
    await tester.pump();
    expect(oculta(), isTrue);
  });

  testWidgets('continuar leva à etapa 2; voltar retorna à 1 com a senha', (
    tester,
  ) async {
    await montar(tester);
    await irParaEtapa2(tester);
    expect(find.text('Crie uma nova senha'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Alterar senha'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Digite sua senha atual'), findsOneWidget);
    expect(find.text('antiga123'), findsOneWidget);
  });

  testWidgets('voltar na etapa 1 fecha a tela', (tester) async {
    await montar(tester);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Segurança'), findsOneWidget);
  });

  testWidgets('etapa 2 valida antes de enviar', (tester) async {
    await montar(tester);
    await irParaEtapa2(tester);
    final campos = find.byType(TextField);

    await tester.enterText(campos.at(0), 'nova12345');
    await tester.pump();
    expect(botao(tester).onPressed, isNull);

    await tester.enterText(campos.at(1), 'outra1234');
    await tester.pump();
    await tester.tap(find.text('Alterar senha'));
    await tester.pump();
    expect(find.text('As senhas não coincidem'), findsOneWidget);

    await tester.enterText(campos.at(0), 'curta');
    await tester.enterText(campos.at(1), 'curta');
    await tester.tap(find.text('Alterar senha'));
    await tester.pump();
    expect(find.text('Mínimo 8 caracteres'), findsOneWidget);

    await tester.enterText(campos.at(0), 'antiga123');
    await tester.enterText(campos.at(1), 'antiga123');
    await tester.tap(find.text('Alterar senha'));
    await tester.pump();
    expect(
      find.text('A nova senha precisa ser diferente da atual'),
      findsOneWidget,
    );
    expect(enviados, isEmpty);
  });

  testWidgets('sucesso envia, fecha e avisa', (tester) async {
    await montar(tester);
    await irParaEtapa2(tester);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'nova12345');
    await tester.enterText(campos.at(1), 'nova12345');
    await tester.pump();
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    expect(enviados, [
      {'senha_atual': 'antiga123', 'nova_senha': 'nova12345'},
    ]);
    expect(find.text('Segurança'), findsOneWidget);
    expect(find.text('Senha alterada com sucesso!'), findsOneWidget);
  });

  testWidgets('senha atual errada volta à etapa 1 com o erro', (tester) async {
    await montar(
      tester,
      erro: (o) => Response(
        requestOptions: o,
        statusCode: 400,
        data: {
          'error': {
            'code': 'WRONG_PASSWORD',
            'message': 'Senha atual incorreta',
            'field': 'senha_atual',
          },
        },
      ),
    );
    await irParaEtapa2(tester);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'nova12345');
    await tester.enterText(campos.at(1), 'nova12345');
    await tester.pump();
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Digite sua senha atual'), findsOneWidget);
    expect(find.text('Senha atual incorreta'), findsOneWidget);

    // Ao digitar de novo, o erro some.
    await tester.enterText(find.byType(TextField), 'outra');
    await tester.pump();
    expect(find.text('Senha atual incorreta'), findsNothing);
  });

  testWidgets('outro erro fica na etapa 2 com a mensagem', (tester) async {
    await montar(
      tester,
      erro: (o) => Response(requestOptions: o, statusCode: 500),
    );
    await irParaEtapa2(tester);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'nova12345');
    await tester.enterText(campos.at(1), 'nova12345');
    await tester.pump();
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Crie uma nova senha'), findsOneWidget);
    expect(find.text('Não foi possível alterar a senha.'), findsOneWidget);
  });

  testWidgets('Enter ou voltar durante o envio não repetem nem mudam a etapa', (
    tester,
  ) async {
    final resposta = Completer<void>();
    await montar(tester, segurar: resposta.future);
    await irParaEtapa2(tester);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'nova12345');
    await tester.enterText(campos.at(1), 'nova12345');
    await tester.pump();
    await tester.tap(find.text('Alterar senha'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(enviados, hasLength(1));

    await tester.showKeyboard(campos.at(1));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));

    expect(enviados, hasLength(1));
    expect(find.text('Crie uma nova senha'), findsOneWidget);

    resposta.complete();
    await tester.pumpAndSettle();
    expect(find.text('Senha alterada com sucesso!'), findsOneWidget);
  });

  testWidgets('tela estreita com fonte grande não estoura', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await montar(tester);
    await irParaEtapa2(tester);
    expect(tester.takeException(), isNull);
  });
}
