import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/models/order_model.dart';

void main() {
  group('OrderModel.fromJson', () {
    test('normaliza tipos e mapas JSON nao tipados', () {
      final order = OrderModel.fromJson({
        'id': 42,
        'codigo_os': ' OS-42 ',
        'status': 'AGENDADO',
        'valor_final': '199.90',
        'data_agendada': '2026-07-29T10:00:00Z',
        'cliente': <Object?, Object?>{'nome': ' Ana '},
        'prestador': <Object?, Object?>{'id': 7, 'nome': 'Bruno'},
        'endereco': <Object?, Object?>{
          'rua': 'Rua A',
          'numero': 10,
          'latitude': '-23.5',
          'longitude': -46.6,
        },
        'proposta': <Object?, Object?>{'mensagem': 'Instalacao'},
        'cliente_aprovou': 1,
      });

      expect(order.id, '42');
      expect(order.codigoOs, 'OS-42');
      expect(order.valorFinal, 199.90);
      expect(order.dataAgendada, DateTime.utc(2026, 7, 29, 10));
      expect(order.clienteNome, 'Ana');
      expect(order.prestadorId, '7');
      expect(order.enderecoNumero, '10');
      expect(order.enderecoLat, -23.5);
      expect(order.enderecoLng, -46.6);
      expect(order.servicoTitulo, 'Instalacao');
      expect(order.clienteAprovou, isTrue);
    });

    test('usa valores seguros para payload incompleto ou invalido', () {
      final order = OrderModel.fromJson({
        'valor_final': 'invalido',
        'data_inicio': 42,
        'endereco': 'invalido',
        'cliente_aprovou': 'invalido',
      });

      expect(order.id, isEmpty);
      expect(order.valorFinal, 0);
      expect(order.dataInicio, isNull);
      expect(order.enderecoLat, isNull);
      expect(order.clienteAprovou, isFalse);
      expect(order.enderecoCompleto, isEmpty);
    });
  });
}
