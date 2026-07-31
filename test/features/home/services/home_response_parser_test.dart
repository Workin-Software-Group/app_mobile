import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/home/services/home_response_parser.dart';

void main() {
  group('homeListFromPayload', () {
    test(
      'extrai mapas de uma resposta envelopada e ignora itens invalidos',
      () {
        final items = homeListFromPayload({
          'data': {
            'orders': [
              {'id': 1},
              null,
              'invalido',
            ],
          },
        }, 'orders');

        expect(items, hasLength(1));
        expect(items.single['id'], 1);
      },
    );

    test('aceita uma lista direta e retorna vazio para formato inesperado', () {
      expect(
        homeListFromPayload([
          {'id': 1},
        ], 'orders'),
        hasLength(1),
      );
      expect(homeListFromPayload('invalido', 'orders'), isEmpty);
    });
  });

  group('conversores da home', () {
    test('normalizam numeros e booleanos recebidos como texto', () {
      expect(homeDoubleFromValue('4.75'), 4.75);
      expect(homeIntFromValue('12.9'), 12);
      expect(homeBoolFromValue('true'), isTrue);
      expect(homeBoolFromValue('0'), isFalse);
    });

    test('usam valores seguros quando os tipos sao invalidos', () {
      expect(homeDoubleFromValue('invalido'), 0);
      expect(homeIntFromValue(<String>[]), 0);
      expect(homeBoolFromValue('invalido', fallback: true), isTrue);
      expect(homeStringFromValue('  ', fallback: 'padrao'), 'padrao');
    });
  });

  test('homeMapFromPayload rejeita resposta que nao contem um mapa', () {
    expect(() => homeMapFromPayload(<String>[]), throwsFormatException);
  });
}
