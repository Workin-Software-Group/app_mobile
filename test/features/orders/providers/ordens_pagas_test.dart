import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/models/order_model.dart';
import 'package:workin/features/orders/providers/ordens_pagas.dart';

void main() {
  const ordem = OrderModel(
    id: 'os-1',
    codigoOs: 'OS-1',
    status: 'AGUARDANDO_PAGAMENTO',
    valorFinal: 100,
  );

  test('não mascara pagamento pendente na visão do prestador', () {
    final vista = statusAposPagamentoLocal(ordem, {'os-1'}, isProvider: true);
    expect(vista.status, 'AGUARDANDO_PAGAMENTO');
  });

  test('cliente vê pagamento confirmado só no cache local', () {
    final vista = statusAposPagamentoLocal(ordem, {'os-1'});
    expect(vista.status, 'PAGAMENTO_CONFIRMADO');
  });
}
