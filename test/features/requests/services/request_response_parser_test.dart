import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/requests/services/request_response_parser.dart';

void main() {
  test('extrai solicitacao de envelopes aninhados', () {
    final request = parseRequestMap({
      'data': {
        'request': {'id': 1},
      },
    });
    expect(request['id'], 1);
  });

  test('extrai lista e ignora itens invalidos', () {
    final requests = parseRequestList({
      'data': {
        'requests': [
          {'id': 1},
          null,
          'invalida',
        ],
      },
    }, 'requests');
    expect(requests, hasLength(1));
  });

  test('rejeita formatos inesperados', () {
    expect(() => parseRequestMap(<String>[]), throwsFormatException);
    expect(
      () => parseRequestList({'data': {}}, 'requests'),
      throwsFormatException,
    );
  });
}
