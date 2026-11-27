import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/discovery/models/provider_model.dart';

void main() {
  group('ProviderModel.fromJson', () {
    test('converte valores recebidos em formatos JSON variados', () {
      final provider = ProviderModel.fromJson({
        'id': 42,
        'usuario': <Object?, Object?>{
          'id': 7,
          'nome': '  Maria  ',
          'is_verificado': 1,
          'is_premium': 1,
        },
        'avaliacao': '4.8',
        'total_avaliacoes': '12',
        'total_servicos': 9.9,
        'taxa_cancelamento': '2.5',
        'tempo_resposta_minutos': '45',
        'is_ativo': 'false',
        'distancia_km': '1.25',
        'preco_from': 80,
        'foto_capa': '  https://example.com/capa.jpg  ',
        'latitude': '-23.55',
        'longitude': -46.63,
        'categorias': ['Limpeza', null, ''],
      });

      expect(provider.id, '42');
      expect(provider.userId, '7');
      expect(provider.nome, 'Maria');
      expect(provider.avaliacao, 4.8);
      expect(provider.totalAvaliacoes, 12);
      expect(provider.totalServicos, 9);
      expect(provider.taxaCancelamento, 2.5);
      expect(provider.tempoRespostaMinutos, 45);
      expect(provider.isAtivo, isFalse);
      expect(provider.isVerificado, isTrue);
      expect(provider.isPremium, isTrue);
      expect(provider.distanciaKm, 1.25);
      expect(provider.precoFrom, 80);
      expect(provider.fotoCapa, 'https://example.com/capa.jpg');
      expect(provider.location?.latitude, -23.55);
      expect(provider.location?.longitude, -46.63);
      expect(provider.categorias, ['Limpeza']);
    });

    test('usa valores seguros quando o payload e invalido ou incompleto', () {
      final provider = ProviderModel.fromJson({
        'avaliacao': 'invalida',
        'total_servicos': <String>[],
        'is_ativo': 'desconhecido',
        'latitude': 'invalida',
        'longitude': 10,
        'categorias': 'Limpeza',
      });

      expect(provider.id, isEmpty);
      expect(provider.nome, 'Prestador');
      expect(provider.avaliacao, 0);
      expect(provider.totalServicos, 0);
      expect(provider.isAtivo, isTrue);
      expect(provider.isVerificado, isFalse);
      expect(provider.isPremium, isFalse);
      expect(provider.location, isNull);
      expect(provider.categorias, isEmpty);
      expect(provider.fotoCapa, isNull);
    });
  });
}
