import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workin/core/network/api_client.dart';
import 'package:workin/features/requests/screens/provider_request_detail_screen.dart';
import 'package:workin/features/requests/services/request_schedule_check.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  tearDown(ApiClient.reset);

  testWidgets('prestador vê data e conflito ao abrir a proposta', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var horarioLivre = false;
    ApiClient.dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final dados = options.path.endsWith('/schedule-check')
              ? {
                  'disponivel': horarioLivre,
                  if (!horarioLivre)
                    'mensagem': 'Este horário conflita com a agenda.',
                }
              : {
                  'id': 'pedido',
                  'titulo': 'Manutenção',
                  'descricao': 'Serviço residencial',
                  'status': 'ABERTA',
                  'data_atendimento': '2027-01-12',
                  'hora_atendimento': '14:00',
                };
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'data': dados},
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ProviderRequestDetailScreen(requestId: 'pedido'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Para 12/01/2027 às 14:00'), findsOneWidget);
    await tester.tap(find.text('Enviar proposta'));
    await tester.pumpAndSettle();
    expect(find.text('Este horário conflita com a agenda.'), findsOneWidget);
    final confirmar = find.widgetWithText(ElevatedButton, 'Confirmar proposta');
    expect(tester.widget<ElevatedButton>(confirmar).onPressed, isNull);

    horarioLivre = true;
    final recarregada = container.refresh(
      requestScheduleCheckProvider('pedido').future,
    );
    await tester.pumpAndSettle();
    expect((await recarregada).disponivel, isTrue);
    await tester.pumpAndSettle();
    expect(
      find.text('Disponibilidade verificada para esta solicitação.'),
      findsOneWidget,
    );
    expect(tester.widget<ElevatedButton>(confirmar).onPressed, isNotNull);
  });
}
