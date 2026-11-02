import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/constants/app_theme.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/orders/screens/order_detail_screen.dart';

Future<void> _abrir(
  WidgetTester tester, {
  required String status,
  required bool isProvider,
  String? dataAgendada,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  ApiClient.reset();
  ApiClient.dio.interceptors.clear();
  ApiClient.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) => handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'data': {
              'id': 'os-1',
              'codigo_os': 'OS-2026-00077',
              'status': status,
              'valor_final': 180.0,
              'data_agendada': dataAgendada,
              'chat': {'id': 'chat-1'},
              'cliente': {'nome': 'Ana Cliente'},
              'prestador': {'nome': 'Carlos Mendes'},
            },
          },
        ),
      ),
    ),
  );
  addTearDown(ApiClient.reset);
  final router = GoRouter(
    initialLocation: '/os',
    routes: [
      GoRoute(
        path: '/os',
        builder: (_, _) =>
            OrderDetailScreen(orderId: 'os-1', isProvider: isProvider),
      ),
      GoRoute(
        path: '/payment/:orderId',
        builder: (_, _) => const Scaffold(body: Text('Tela do Pix')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('OS recém-criada: prestador agenda, cliente ainda não paga', (
    tester,
  ) async {
    await _abrir(tester, status: 'AGUARDANDO_AGENDAMENTO', isProvider: true);
    expect(find.text('Agendar serviço'), findsOneWidget);
    expect(find.text('Agende o serviço'), findsOneWidget);

    await _abrir(tester, status: 'AGUARDANDO_AGENDAMENTO', isProvider: false);
    expect(find.text('Aguardando agendamento'), findsWidgets);
    expect(find.textContaining('Pagar'), findsNothing);
  });

  testWidgets(
    'depois de agendar, o cliente paga e o prestador pode mudar a data',
    (tester) async {
      await _abrir(
        tester,
        status: 'AGUARDANDO_PAGAMENTO',
        isProvider: false,
        dataAgendada: '2026-11-10T13:00:00',
      );
      expect(find.text('Pague para confirmar'), findsOneWidget);
      await tester.tap(find.text('Pagar e confirmar agendamento'));
      await tester.pumpAndSettle();
      expect(find.text('Tela do Pix'), findsOneWidget);

      await _abrir(
        tester,
        status: 'AGUARDANDO_PAGAMENTO',
        isProvider: true,
        dataAgendada: '2026-11-10T13:00:00',
      );
      expect(find.text('Alterar data'), findsOneWidget);
      expect(find.text('Marcar chegada ao local ✓'), findsNothing);
    },
  );

  testWidgets('pago e agendado: prestador marca a chegada', (tester) async {
    await _abrir(
      tester,
      status: 'AGENDADO',
      isProvider: true,
      dataAgendada: '2026-11-10T13:00:00',
    );
    expect(find.text('Marcar chegada ao local ✓'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
