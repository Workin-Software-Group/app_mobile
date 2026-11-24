import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/wallet/screens/pix_key_screen.dart';
import 'package:workin/features/wallet/screens/wallet_screen.dart';
import 'package:workin/features/wallet/screens/withdraw_screen.dart';
import 'package:workin/features/wallet/screens/withdrawal_detail_screen.dart';

const _chave = {
  'id': 'chave-1',
  'tipo_chave': 'CPF',
  'chave_mascarada': '***.982.247-**',
  'titular': 'Carlos',
  'liberada_em': null,
};

class _Api {
  Object? chave = _chave;
  double saldo = 1000;
  Map<String, dynamic> saque = {
    'id': 'saque-1',
    'valor': 500,
    'status': 'SOLICITADO',
    'destino': '***.982.247-**',
    'solicitado_em': '2026-11-04T12:00:00',
  };
  Response<dynamic> Function(RequestOptions)? aoSacar;
  final enviados = <Map<String, dynamic>>[];

  void instalar() {
    ApiClient.reset();
    ApiClient.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method == 'POST') {
              enviados.add(Map<String, dynamic>.from(options.data as Map));
            }
            if (options.method == 'POST' &&
                options.path == '/withdrawals' &&
                aoSacar != null) {
              final resposta = aoSacar!(options);
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: resposta,
                  type: DioExceptionType.badResponse,
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'data': _dados(options)},
              ),
            );
          },
        ),
      );
  }

  Object? _dados(RequestOptions options) {
    if (options.path == '/wallet') {
      return {
        'saldo': saldo,
        'saldo_bloqueado': 250,
        'saque_minimo': 20,
        'saque_prazo_dias_uteis': 2,
      };
    }
    if (options.path == '/wallet/statement') return [];
    if (options.path == '/bank-accounts') {
      return options.method == 'POST' ? _chave : [if (chave != null) chave];
    }
    if (options.path == '/withdrawals' && options.method == 'GET') return [];
    return saque;
  }
}

Widget _app(String inicio) {
  Widget tela(String nome) => Scaffold(body: Text(nome));
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: inicio,
        routes: [
          GoRoute(path: '/provider', builder: (_, _) => tela('home')),
          GoRoute(path: '/wallet', builder: (_, _) => const WalletScreen()),
          GoRoute(
            path: '/wallet/withdraw',
            builder: (_, _) => const WithdrawScreen(),
          ),
          GoRoute(
            path: '/wallet/pix-key',
            builder: (_, _) => const PixKeyScreen(),
          ),
          GoRoute(
            path: '/wallet/withdrawals/:id',
            builder: (_, state) => WithdrawalDetailScreen(
              withdrawalId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _digitarValor(WidgetTester tester, String digitos) async {
  await tester.enterText(find.byKey(const ValueKey('valor-saque')), digitos);
  await tester.pumpAndSettle();
}

void main() {
  late _Api api;

  setUpAll(() => initializeDateFormatting('pt_BR'));

  setUp(() {
    api = _Api()..instalar();
    addTearDown(ApiClient.reset);
  });

  testWidgets('carteira mostra saldo, retido e permite esconder', (
    tester,
  ) async {
    await tester.pumpWidget(_app('/wallet'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.000,00'), findsOneWidget);
    expect(find.textContaining('250,00'), findsOneWidget);
    expect(find.text('***.982.247-**'), findsOneWidget);

    await tester.tap(find.byTooltip('Esconder saldo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.000,00'), findsNothing);
    expect(find.textContaining('250,00'), findsNothing);
  });

  testWidgets('sem chave, Sacar leva ao cadastro da chave primeiro', (
    tester,
  ) async {
    api.chave = null;
    await tester.pumpWidget(_app('/wallet'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma cadastrada'), findsOneWidget);
    await tester.tap(find.byTooltip('Sacar via Pix'));
    await tester.pumpAndSettle();

    expect(find.text('Salvar chave'), findsOneWidget);
  });

  testWidgets('saque envia o valor exato e abre o acompanhamento', (
    tester,
  ) async {
    await tester.pumpWidget(_app('/wallet/withdraw'));
    await tester.pumpAndSettle();

    await _digitarValor(tester, '50000');
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();

    expect(api.enviados.single, {
      'valor': '500.00',
      'conta_bancaria_id': 'chave-1',
    });
    expect(find.text('Em processamento'), findsOneWidget);
    expect(find.textContaining('2 dias úteis'), findsOneWidget);
  });

  testWidgets('valor abaixo do mínimo ou acima do saldo não pode confirmar', (
    tester,
  ) async {
    await tester.pumpWidget(_app('/wallet/withdraw'));
    await tester.pumpAndSettle();

    await _digitarValor(tester, '1000');
    expect(find.textContaining('valor mínimo'), findsOneWidget);
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();
    expect(api.enviados, isEmpty);

    await _digitarValor(tester, '200000');
    expect(find.textContaining('maior que o saldo'), findsOneWidget);
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();
    expect(api.enviados, isEmpty);
  });

  testWidgets('Sacar tudo preenche o saldo disponível', (tester) async {
    api.saldo = 123.45;
    await tester.pumpWidget(_app('/wallet/withdraw'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sacar tudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();

    expect(api.enviados.single['valor'], '123.45');
  });

  testWidgets('chave em carência bloqueia o saque e avisa quando libera', (
    tester,
  ) async {
    api.chave = {
      ..._chave,
      'liberada_em': DateTime.now()
          .toUtc()
          .add(const Duration(hours: 20))
          .toIso8601String(),
    };
    await tester.pumpWidget(_app('/wallet/withdraw'));
    await tester.pumpAndSettle();

    await _digitarValor(tester, '50000');
    expect(find.textContaining('saque libera em'), findsOneWidget);
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();

    expect(api.enviados, isEmpty);
  });

  testWidgets('erro do servidor aparece e mantém a tela', (tester) async {
    api.aoSacar = (options) => Response(
      requestOptions: options,
      statusCode: 400,
      data: {
        'error': {
          'code': 'DAILY_LIMIT_EXCEEDED',
          'message': 'Limite diário atingido.',
        },
      },
    );
    await tester.pumpWidget(_app('/wallet/withdraw'));
    await tester.pumpAndSettle();

    await _digitarValor(tester, '50000');
    await tester.tap(find.textContaining('Confirmar saque de'));
    await tester.pumpAndSettle();

    expect(find.text('Limite diário atingido.'), findsOneWidget);
    expect(find.text('Sacar tudo'), findsOneWidget);
  });

  testWidgets('chave por e-mail pede o documento do titular', (tester) async {
    await tester.pumpWidget(_app('/wallet/pix-key'));
    await tester.pumpAndSettle();

    expect(find.textContaining('bloqueados por 24 horas'), findsOneWidget);
    expect(find.text('CPF ou CNPJ do titular'), findsNothing);

    await tester.tap(find.text('E-mail'));
    await tester.pumpAndSettle();

    expect(find.text('CPF ou CNPJ do titular'), findsOneWidget);
  });

  testWidgets('saque que falhou mostra o motivo', (tester) async {
    api.saque = {
      ...api.saque,
      'status': 'FALHOU',
      'motivo_falha': 'Chave Pix inexistente.',
    };
    await tester.pumpWidget(_app('/wallet/withdrawals/saque-1'));
    await tester.pumpAndSettle();

    expect(find.text('Saque não concluído'), findsOneWidget);
    expect(find.textContaining('Chave Pix inexistente.'), findsOneWidget);
    expect(find.text('Em processamento'), findsNothing);
  });
}
