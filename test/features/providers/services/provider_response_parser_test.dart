import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/providers/services/provider_response_parser.dart';

void main() {
  test('extrai mapa de prestador', () {
    final provider = parseProviderMap({
      'data': {'id': 1},
    });
    expect(provider['id'], 1);
  });

  test('extrai categorias e ignora itens invalidos', () {
    final categories = parseProviderList({
      'data': {
        'categories': [
          {'id': 1},
          null,
          'invalida',
        ],
      },
    }, 'categories');
    expect(categories, hasLength(1));
  });

  test('rejeita formatos inesperados', () {
    expect(() => parseProviderMap(<String>[]), throwsFormatException);
    expect(
      () => parseProviderList({'data': {}}, 'categories'),
      throwsFormatException,
    );
  });

  test('normaliza nota recebida como texto', () {
    expect(parseProviderDouble('4.9'), 4.9);
    expect(parseProviderDouble('invalida'), 0);
  });
}
