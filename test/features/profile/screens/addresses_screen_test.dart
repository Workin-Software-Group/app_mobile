import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/profile/screens/addresses_screen.dart';

const _casa = AddressModel(
  id: 'a1',
  apelido: 'Casa',
  logradouro: 'R. Blair Belão',
  numero: '172',
  complemento: 'Fundos',
  bairro: 'Jardim Morumbi',
  cidade: 'Araras',
  estado: 'SP',
  cep: '13600-000',
  isPrincipal: true,
);

const _trabalho = AddressModel(
  id: 'a2',
  apelido: 'Trabalho',
  logradouro: 'R. Maria Helena Sorato Ferreira',
  numero: '173',
  bairro: 'Portal do Sol',
  cidade: 'Araras',
  estado: 'SP',
  cep: '13600-001',
);

void main() {
  group('filtrarEnderecos', () {
    test('termo vazio devolve todos', () {
      expect(filtrarEnderecos([_casa, _trabalho], '  '), [_casa, _trabalho]);
    });

    test('busca por rua sem acento, número, bairro ou apelido', () {
      expect(filtrarEnderecos([_casa, _trabalho], 'belao'), [_casa]);
      expect(filtrarEnderecos([_casa, _trabalho], '173'), [_trabalho]);
      expect(filtrarEnderecos([_casa, _trabalho], 'portal'), [_trabalho]);
      expect(filtrarEnderecos([_casa, _trabalho], 'CASA'), [_casa]);
      expect(filtrarEnderecos([_casa, _trabalho], 'maria 173'), [_trabalho]);
    });
  });

  group('tela', () {
    late List<String> chamadas;

    Future<void> montar(
      WidgetTester tester, {
      List<AddressModel> enderecos = const [_casa, _trabalho],
      List<AddressModel> Function()? fonte,
    }) async {
      chamadas = [];
      ApiClient.reset();
      addTearDown(ApiClient.reset);
      ApiClient.dio.interceptors
        ..clear()
        ..add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              chamadas.add('${o.method} ${o.path} ${o.data ?? ''}');
              h.resolve(
                Response(
                  requestOptions: o,
                  statusCode: 200,
                  data: {'data': {}},
                ),
              );
            },
          ),
        );
      final router = GoRouter(
        initialLocation: '/inicio',
        routes: [
          GoRoute(
            path: '/inicio',
            builder: (_, _) => const Scaffold(body: Text('Início')),
            routes: [
              GoRoute(
                path: 'enderecos',
                builder: (_, _) => const AddressesScreen(),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            addressesProvider.overrideWith(
              (_) async => fonte?.call() ?? enderecos,
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      router.push('/inicio/enderecos');
      await tester.pumpAndSettle();
    }

    testWidgets('topo, busca, adicionar e linhas do card', (tester) async {
      await montar(tester);
      expect(find.text('MEUS ENDEREÇOS'), findsOneWidget);
      expect(find.text('Buscar endereço e número'), findsOneWidget);
      expect(find.text('Adicionar novo endereço'), findsOneWidget);
      expect(find.text('Preencha pelo CEP'), findsOneWidget);
      expect(find.text('R. Blair Belão, 172'), findsOneWidget);
      expect(find.text('Jardim Morumbi, Araras - SP'), findsOneWidget);
      expect(find.text('Casa · Fundos'), findsOneWidget);
      expect(find.byKey(const Key('principal-a1')), findsOneWidget);
      expect(find.byKey(const Key('principal-a2')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('busca filtra e avisa quando nada encontrado', (tester) async {
      await montar(tester);
      await tester.enterText(find.byType(TextField), 'portal');
      await tester.pump();
      expect(find.text('R. Blair Belão, 172'), findsNothing);
      expect(find.text('R. Maria Helena Sorato Ferreira, 173'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text('Nenhum endereço encontrado'), findsOneWidget);
    });

    testWidgets('tocar no card torna o endereço principal', (tester) async {
      await montar(tester);
      await tester.tap(find.text('R. Maria Helena Sorato Ferreira, 173'));
      await tester.pumpAndSettle();
      expect(chamadas, ['PUT /addresses/a2 {is_principal: true}']);
    });

    testWidgets('tocar no principal não chama a API', (tester) async {
      await montar(tester);
      await tester.tap(find.text('R. Blair Belão, 172'));
      await tester.pumpAndSettle();
      expect(chamadas, isEmpty);
    });

    testWidgets('menu do card: editar abre o formulário', (tester) async {
      await montar(tester);
      await tester.tap(find.byTooltip('Opções de R. Blair Belão, 172'));
      await tester.pumpAndSettle();
      expect(find.text('Definir como principal'), findsNothing);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(find.text('Salvar endereço'), findsOneWidget);
    });

    testWidgets('menu do card: definir como principal', (tester) async {
      await montar(tester);
      await tester.tap(
        find.byTooltip('Opções de R. Maria Helena Sorato Ferreira, 173'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Definir como principal'));
      await tester.pumpAndSettle();
      expect(chamadas, ['PUT /addresses/a2 {is_principal: true}']);
    });

    testWidgets('menu do card: remover pede confirmação', (tester) async {
      await montar(tester);
      await tester.tap(find.byTooltip('Opções de R. Blair Belão, 172'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
      expect(chamadas, isEmpty);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remover'));
      await tester.pumpAndSettle();
      expect(chamadas, ['DELETE /addresses/a1 ']);
    });

    testWidgets('adicionar abre o formulário vazio', (tester) async {
      await montar(tester);
      await tester.tap(find.text('Adicionar novo endereço'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar endereço'), findsOneWidget);
    });

    testWidgets('lista vazia mantém busca escondida e o adicionar', (
      tester,
    ) async {
      await montar(tester, enderecos: const []);
      expect(find.text('Nenhum endereço'), findsOneWidget);
      expect(find.text('Adicionar novo endereço'), findsOneWidget);
      expect(find.text('Buscar endereço e número'), findsNothing);
    });

    testWidgets('busca é limpa quando a lista fica vazia', (tester) async {
      var atual = [_casa];
      await montar(tester, fonte: () => atual);
      await tester.enterText(find.byType(TextField), 'casa');
      await tester.pump();

      atual = [];
      await tester.tap(find.byTooltip('Opções de R. Blair Belão, 172'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remover'));
      await tester.pumpAndSettle();
      expect(find.text('Nenhum endereço'), findsOneWidget);

      atual = [_trabalho];
      ProviderScope.containerOf(
        tester.element(find.byType(AddressesScreen)),
      ).invalidate(addressesProvider);
      await tester.pumpAndSettle();
      expect(find.text('R. Maria Helena Sorato Ferreira, 173'), findsOneWidget);
      expect(find.text('Nenhum endereço encontrado'), findsNothing);
    });

    testWidgets('tela estreita com fonte grande não estoura', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await montar(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
