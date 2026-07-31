import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/profile/services/profile_response_parser.dart';

void main() {
  group('parser de respostas do perfil', () {
    test('extrai mapa de envelope data', () {
      final data = profileMapFromResponse({
        'data': {'score': 8},
      });

      expect(data['score'], 8);
    });

    test('extrai listas e ignora itens invalidos', () {
      final items = profileListFromResponse({
        'data': {
          'sessions': [
            {'id': 1},
            null,
            'invalido',
          ],
        },
      }, 'sessions');

      expect(items, hasLength(1));
      expect(items.single['id'], 1);
    });

    test('rejeita formatos inesperados', () {
      expect(() => profileMapFromResponse(<String>[]), throwsFormatException);
      expect(
        () => profileListFromResponse({'data': {}}, 'sessions'),
        throwsFormatException,
      );
    });
  });

  test('conversores normalizam tipos variados', () {
    expect(profileString(42), '42');
    expect(profileNullableString('  '), isNull);
    expect(profileDouble('7.5'), 7.5);
    expect(profileBool('true'), isTrue);
    expect(profileBool('invalido', fallback: true), isTrue);
  });
}
