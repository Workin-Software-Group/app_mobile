import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/discovery/models/provider_model.dart';
import 'package:workin/features/discovery/services/search_ia_session.dart';

const _providerA = ProviderModel(id: 'a', userId: 'u1', nome: 'Ana');
const _providerB = ProviderModel(id: 'b', userId: 'u2', nome: 'Bruno');
const _providerC = ProviderModel(id: 'c', userId: 'u3', nome: 'Carla');

void main() {
  group('buildSearchIASessionId', () {
    test('usa id do usuario quando autenticado', () {
      expect(
        buildSearchIASessionId('42', scope: 'search'),
        'user-42-search',
      );
    });

    test('usa guest quando usuario nao informado', () {
      expect(buildSearchIASessionId(null, scope: 'home'), 'guest-home');
      expect(buildSearchIASessionId('', scope: 'home'), 'guest-home');
    });
  });

  group('mergeAiSuggestedProviders', () {
    test('retorna apenas prestadores que nao estao na lista REST', () {
      final merged = mergeAiSuggestedProviders(
        restResults: [_providerA, _providerB],
        aiProviders: [_providerB, _providerC],
      );

      expect(merged, [_providerC]);
    });

    test('retorna lista vazia quando IA nao traz novos prestadores', () {
      final merged = mergeAiSuggestedProviders(
        restResults: [_providerA],
        aiProviders: [_providerA],
      );

      expect(merged, isEmpty);
    });
  });
}
