import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/services/order_response_parser.dart';

void main() {
  group('parseOrderMap', () {
    test('extrai ordem de envelopes aninhados', () {
      final order = parseOrderMap({
        'data': {
          'order': {'id': 'abc'},
        },
      });

      expect(order['id'], 'abc');
    });

    test('rejeita resposta que nao contem mapa', () {
      expect(() => parseOrderMap(<String>[]), throwsFormatException);
    });
  });

  group('parseOrderList', () {
    test('extrai mapas e ignora itens invalidos', () {
      final orders = parseOrderList({
        'data': {
          'orders': [
            {'id': 1},
            null,
            'invalida',
          ],
        },
      }, 'orders');

      expect(orders, hasLength(1));
      expect(orders.single['id'], 1);
    });

    test('aceita lista direta e rejeita formato inesperado', () {
      expect(
        parseOrderList([
          {'id': 1},
        ], 'orders'),
        hasLength(1),
      );
      expect(
        () => parseOrderList({'data': {}}, 'orders'),
        throwsFormatException,
      );
    });
  });
}
