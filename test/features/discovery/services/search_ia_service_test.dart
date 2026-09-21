import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/discovery/services/search_ia_service.dart';

void main() {
  group('SearchIAResult.fromJson', () {
    test('ignora itens que nao sao mapas na lista de prestadores', () {
      final result = SearchIAResult.fromJson({
        'response': 'Encontrei uma opcao.',
        'session_id': 123,
        'providers': <Object?>[
          <Object?, Object?>{'id': 1, 'nome': 'Ana'},
          'item-invalido',
          null,
        ],
      });

      expect(result.response, 'Encontrei uma opcao.');
      expect(result.sessionId, '123');
      expect(result.providers, hasLength(1));
      expect(result.providers.single.nome, 'Ana');
    });

    test('retorna lista vazia quando providers nao e uma lista', () {
      final result = SearchIAResult.fromJson({'providers': 'invalido'});

      expect(result.providers, isEmpty);
      expect(result.sessionId, 'default');
    });
  });

  group('RequestDraftResult.fromJson', () {
    test('lê titulo, descricao, urgencia e categoria da IA', () {
      final result = RequestDraftResult.fromJson({
        'title': 'Trocar chuveiro',
        'description': 'Chuveiro queimado no banheiro.',
        'urgency': 'ALTA',
        'category_hint': 'Eletricista',
      });

      expect(result.title, 'Trocar chuveiro');
      expect(result.description, 'Chuveiro queimado no banheiro.');
      expect(result.urgency, 'ALTA');
      expect(result.categoryHint, 'Eletricista');
    });
  });
}
