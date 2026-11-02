import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/constants/app_theme.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/orders/screens/payment_screen.dart';

// PNG 1x1 transparente.
const _qrPng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

Map<String, dynamic> _pix({
  String id = 'pay-1',
  String status = 'pending',
  String ordemStatus = 'AGUARDANDO_PAGAMENTO',
  Duration expiraEm = const Duration(minutes: 30),
}) => {
  'id': id,
  'ordem_servico_id': 'os-1',
  'status': status,
  'valor_servico': 180.0,
  'taxa_cliente': 4.5,
  'taxa_cliente_percentual': 2.5,
  'valor_total': 184.5,
  'qr_code': status == 'pending' ? '00020126PIXCOPIAECOLA' : null,
  'qr_code_base64': status == 'pending' ? _qrPng : null,
  'expira_em': DateTime.now().toUtc().add(expiraEm).toIso8601String(),
  'ordem_servico_status': ordemStatus,
  'simulado': false,
};

const _order = {
  'id': 'os-1',
  'codigo_os': 'OS-2026-00077',
  'status': 'AGUARDANDO_PAGAMENTO',
  'valor_final': 180.0,
  'data_agendada': '2026-11-10T13:00:00',
  'prestador': {'nome': 'Carlos Mendes'},
};

/// Responde as rotas da API com funções simples; guarda as chamadas feitas.
List<String> _fakeApi(Map<String, Object? Function(RequestOptions)> rotas) {
  final chamadas = <String>[];
  ApiClient.reset();
  ApiClient.dio.interceptors.clear();
  ApiClient.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final chave = '${options.method} ${options.path}';
        chamadas.add(chave);
        final rota = rotas[chave];
        if (rota == null) {
          handler.reject(
            DioException(requestOptions: options, message: 'sem rota: $chave'),
          );
          return;
        }
        final resposta = rota(options);
        if (resposta is DioException) {
          handler.reject(resposta);
          return;
        }
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: resposta),
        );
      },
    ),
  );
  return chamadas;
}

Future<void> _abrir(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(ApiClient.reset);
  final router = GoRouter(
    initialLocation: '/payment/os-1',
    routes: [
      GoRoute(
        path: '/payment/:orderId',
        builder: (_, state) =>
            PaymentScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/payment-success',
        builder: (_, _) => const Scaffold(body: Text('Pagamento confirmado!')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets(
    'mostra valores do servidor e confirma sozinho quando o Pix é pago',
    (tester) async {
      var consultas = 0;
      final chamadas = _fakeApi({
        'POST /payments/pix': (_) => {'data': _pix()},
        'GET /orders/os-1': (_) => {'data': _order},
        'GET /payments/pay-1': (_) {
          consultas++;
          return {
            'data': _pix(status: consultas >= 2 ? 'approved' : 'pending'),
          };
        },
      });

      await _abrir(tester);

      expect(find.text('OS-2026-00077'), findsOneWidget);
      expect(find.text('Carlos Mendes'), findsOneWidget);
      expect(find.text('Agendado para'), findsOneWidget);
      expect(find.text('Taxa Workin (2,5%)'), findsOneWidget);
      expect(find.textContaining('184,50'), findsOneWidget);
      expect(find.textContaining('Aguardando pagamento · 29:'), findsOneWidget);
      expect(find.text('Copiar código Pix'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      // Nada de cartão, boleto ou dados fixos de demonstração.
      expect(find.textContaining('Cartão'), findsNothing);
      expect(find.textContaining('Boleto'), findsNothing);
      expect(find.textContaining('00432'), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Pagamento confirmado!'), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Pagamento confirmado!'), findsOneWidget);
      expect(chamadas.where((c) => c == 'POST /payments/pix'), hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Pix vencido oferece gerar outro', (tester) async {
    var criacoes = 0;
    _fakeApi({
      'POST /payments/pix': (_) {
        criacoes++;
        return {
          'data': criacoes == 1
              ? _pix(expiraEm: const Duration(seconds: -5))
              : _pix(id: 'pay-2'),
        };
      },
      'GET /orders/os-1': (_) => {'data': _order},
      'GET /payments/pay-2': (_) => {'data': _pix(id: 'pay-2')},
    });

    await _abrir(tester);
    expect(find.text('Este Pix expirou'), findsOneWidget);
    expect(find.text('Copiar código Pix'), findsNothing);

    await tester.tap(find.text('Gerar novo Pix'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(criacoes, 2);
    expect(find.text('Este Pix expirou'), findsNothing);
    expect(find.text('Copiar código Pix'), findsOneWidget);
  });

  testWidgets('OS já paga em outra tentativa vai direto para o sucesso', (
    tester,
  ) async {
    _fakeApi({
      'POST /payments/pix': (options) => DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 409,
          data: {
            'error': {
              'code': 'INVALID_STATUS',
              'message': 'Ordem não aguarda pagamento',
            },
          },
        ),
      ),
      'GET /orders/os-1': (_) => {
        'data': {..._order, 'status': 'AGENDADO'},
      },
    });

    await _abrir(tester);
    await tester.pumpAndSettle();

    expect(find.text('Pagamento confirmado!'), findsOneWidget);
  });

  testWidgets(
    'OS ainda sem data explica que o pagamento vem depois do agendamento',
    (tester) async {
      _fakeApi({
        'POST /payments/pix': (options) => DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 409,
            data: {
              'error': {
                'code': 'INVALID_STATUS',
                'message': 'Ordem não aguarda pagamento',
              },
            },
          ),
        ),
        'GET /orders/os-1': (_) => {
          'data': {..._order, 'status': 'AGUARDANDO_AGENDAMENTO'},
        },
      });

      await _abrir(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('ainda não marcou a data'), findsOneWidget);
      expect(find.text('Pagamento confirmado!'), findsNothing);
    },
  );

  testWidgets('erro do gateway mostra a mensagem e permite tentar de novo', (
    tester,
  ) async {
    var tentativas = 0;
    _fakeApi({
      'POST /payments/pix': (options) {
        tentativas++;
        if (tentativas == 1) {
          return DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 502,
              data: {
                'error': {
                  'code': 'PAYMENT_GATEWAY_ERROR',
                  'message':
                      'Não foi possível gerar o Pix agora. Tente novamente.',
                },
              },
            ),
          );
        }
        return {'data': _pix()};
      },
      'GET /orders/os-1': (_) => {'data': _order},
      'GET /payments/pay-1': (_) => {'data': _pix()},
    });

    await _abrir(tester);
    expect(
      find.text('Não foi possível gerar o Pix agora. Tente novamente.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Copiar código Pix'), findsOneWidget);
  });
}
