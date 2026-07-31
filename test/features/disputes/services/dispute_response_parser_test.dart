import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/disputes/services/dispute_response_parser.dart';

void main() {
  group('parseDisputeMap', () {
    test('extrai disputa de envelopes aninhados', () {
      final disputa = parseDisputeMap({
        'data': {
          'dispute': {'id': 'abc'},
        },
      });

      expect(disputa['id'], 'abc');
    });

    test('rejeita resposta que nao contem um mapa', () {
      expect(
        () => parseDisputeMap(<String>['invalida']),
        throwsFormatException,
      );
    });
  });

  group('parseDisputeList', () {
    test('extrai mapas e ignora itens invalidos', () {
      final disputas = parseDisputeList({
        'data': {
          'disputes': [
            {'id': 1},
            null,
            'invalida',
          ],
        },
      });

      expect(disputas, hasLength(1));
      expect(disputas.single['id'], 1);
    });

    test('rejeita payload que nao contem uma lista', () {
      expect(() => parseDisputeList({'data': {}}), throwsFormatException);
    });
  });
}
