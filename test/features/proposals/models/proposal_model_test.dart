import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/proposals/models/proposal_model.dart';

void main() {
  group('ProposalModel.fromJson', () {
    test('normaliza tipos e mapas JSON nao tipados', () {
      final proposal = ProposalModel.fromJson({
        'id': 10,
        'solicitacao_id': 20,
        'prestador': <Object?, Object?>{
          'id': 30,
          'nome': ' Ana ',
          'avaliacao': '4.8',
        },
        'valor': '250.50',
        'prazo_dias': '3',
        'mensagem': 123,
        'rodada_negociacao': '2',
        'criado_em': '2026-07-29T10:00:00Z',
        'solicitacao': <Object?, Object?>{
          'titulo': 'Reparo',
          'cliente': <Object?, Object?>{
            'nome': ' Carla ',
            'foto_perfil': 'https://example.com/carla.jpg',
          },
        },
      });

      expect(proposal.id, '10');
      expect(proposal.solicitacaoId, '20');
      expect(proposal.prestadorId, '30');
      expect(proposal.prestadorNome, 'Ana');
      expect(proposal.prestadorNota, 4.8);
      expect(proposal.valor, 250.50);
      expect(proposal.prazoDias, 3);
      expect(proposal.mensagem, '123');
      expect(proposal.rodadaNegociacao, 2);
      expect(proposal.criadoEm!.toUtc(), DateTime.utc(2026, 7, 29, 10));
      expect(proposal.clienteNome, 'Carla');
      expect(proposal.clienteFoto, 'https://example.com/carla.jpg');
    });

    test('usa valores seguros para payload invalido', () {
      final proposal = ProposalModel.fromJson({
        'valor': 'invalido',
        'prazo_dias': <String>[],
        'criado_em': 42,
        'prestador': 'invalido',
      });

      expect(proposal.valor, 0);
      expect(proposal.prazoDias, 0);
      expect(proposal.rodadaNegociacao, 1);
      expect(proposal.criadoEm, isNull);
      expect(proposal.prestadorNome, isNull);
    });
  });
}
