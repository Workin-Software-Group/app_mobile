import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/proposals/services/proposal_response_parser.dart';

void main() {
  test('extrai mapa de resposta envelopada', () {
    final data = parseProposalMap({
      'data': {'order': 1},
    });
    expect(data['order'], 1);
  });

  test('extrai lista e ignora itens invalidos', () {
    final items = parseProposalList({
      'data': {
        'rounds': [
          {'id': 1},
          null,
          'invalido',
        ],
      },
    }, 'rounds');
    expect(items, hasLength(1));
  });

  test('rejeita formatos inesperados', () {
    expect(() => parseProposalMap(<String>[]), throwsFormatException);
    expect(
      () => parseProposalList({'data': {}}, 'rounds'),
      throwsFormatException,
    );
  });
}
