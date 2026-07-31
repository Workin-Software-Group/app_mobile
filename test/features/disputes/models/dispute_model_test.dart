import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/disputes/models/dispute_model.dart';

void main() {
  group('DisputeModel.fromJson', () {
    test('normaliza tipos e aceita mapas JSON nao tipados', () {
      final disputa = DisputeModel.fromJson({
        'id': 123,
        'ordem_servico': <Object?, Object?>{'id': 456, 'codigo_os': 'OS-10'},
        'cliente': <Object?, Object?>{'nome': ' Ana '},
        'prestador': <Object?, Object?>{'nome': 'Bruno'},
        'valor_em_retencao': '150.75',
        'criado_em': '2026-07-29T12:00:00Z',
        'timeline': <Object?>[
          <Object?, Object?>{'titulo': 'Aberta', 'concluido': 1},
          'evento-invalido',
        ],
      });

      expect(disputa.id, '123');
      expect(disputa.codigoDisputa, 'DSP-123');
      expect(disputa.ordemServicoId, '456');
      expect(disputa.codigoOs, 'OS-10');
      expect(disputa.clienteNome, 'Ana');
      expect(disputa.prestadorNome, 'Bruno');
      expect(disputa.valorEmRetencao, 150.75);
      expect(disputa.criadoEm, DateTime.utc(2026, 7, 29, 12));
      expect(disputa.timeline, hasLength(1));
      expect(disputa.timeline.single.concluido, isTrue);
    });

    test('usa valores seguros para payload incompleto ou invalido', () {
      final disputa = DisputeModel.fromJson({
        'valor': 'invalido',
        'criado_em': 42,
        'timeline': 'invalida',
      });

      expect(disputa.codigoDisputa, 'DSP-0000');
      expect(disputa.status, 'ABERTA');
      expect(disputa.clienteNome, 'Cliente');
      expect(disputa.prestadorNome, 'Prestador');
      expect(disputa.valorEmRetencao, 0);
      expect(disputa.criadoEm, isNull);
      expect(disputa.timeline, isEmpty);
    });
  });
}
