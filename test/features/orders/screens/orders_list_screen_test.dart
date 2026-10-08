import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/widgets/error_state.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/orders/screens/orders_list_screen.dart';
import 'package:workin/features/requests/models/request_model.dart';

void main() {
  final order = OrderModel.fromJson({
    'id': 'o1',
    'codigo_os': 'OS-1',
    'status': 'AGENDADO',
    'valor_final': 150.0,
    'servico_titulo': 'Montagem de móveis',
    'prestador': {'id': 'p1', 'nome': 'Marcus', 'foto_perfil': null},
  });

  Future<void> pump(
    WidgetTester tester, {
    required List<OrderModel> orders,
    bool isProvider = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ordersProvider.overrideWith((ref, filter) async => orders),
          clientOpenRequestsProvider.overrideWith(
            (ref) async => const <RequestModel>[],
          ),
        ],
        child: MaterialApp(home: OrdersListScreen(isProvider: isProvider)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cliente vê as OS carregadas', (tester) async {
    await pump(tester, orders: [order]);

    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Montagem de móveis'), findsOneWidget);
  });

  testWidgets('prestador vê as OS carregadas', (tester) async {
    await pump(tester, orders: [order], isProvider: true);

    expect(find.byType(ErrorState), findsNothing);
    expect(find.text('Montagem de móveis'), findsOneWidget);
  });

  testWidgets('cliente sem OS não vê erro', (tester) async {
    await pump(tester, orders: const []);

    expect(find.byType(ErrorState), findsNothing);
  });
}
