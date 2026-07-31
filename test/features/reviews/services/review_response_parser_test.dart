import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/reviews/services/review_response_parser.dart';

void main() {
  test('extrai avaliacoes e ignora itens invalidos', () {
    final reviews = parseReviewList({
      'data': {
        'reviews': [
          {'id': 1},
          null,
          'invalida',
        ],
      },
    }, 'reviews');
    expect(reviews, hasLength(1));
  });

  test('rejeita resposta sem lista', () {
    expect(
      () => parseReviewList({'data': {}}, 'reviews'),
      throwsFormatException,
    );
  });
}
