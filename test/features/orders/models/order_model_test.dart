import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/models/order_model.dart';

void main() {
  group('OrderModel.fromJson', () {
    test('normaliza tipos e mapas JSON nao tipados', () {
      final order = OrderModel.fromJson({
        'id': 42,
        'codigo_os': ' OS-42 ',
        'status': 'AGENDADO',
        'valor_final': '199.90',
        'data_agendada': '2026-07-29T10:00:00Z',
        'cliente': <Object?, Object?>{'nome': ' Ana '},
        'prestador': <Object?, Object?>{'id': 7, 'nome': 'Bruno'},
        'endereco': <Object?, Object?>{
          'rua': 'Rua A',
          'numero': 10,
          'latitude': '-23.5',
          'longitude': -46.6,
        },
        'proposta': <Object?, Object?>{'mensagem': 'Instalacao'},
        'cliente_aprovou': 1,
      });

      expect(order.id, '42');
      expect(order.codigoOs, 'OS-42');
      expect(order.valorFinal, 199.90);
      expect(order.dataAgendada, DateTime.utc(2026, 7, 29, 10).toLocal());
      expect(order.clienteNome, 'Ana');
      expect(order.prestadorId, '7');
      expect(order.enderecoNumero, '10');
      expect(order.enderecoLat, -23.5);
      expect(order.enderecoLng, -46.6);
      expect(order.servicoTitulo, 'Instalacao');
      expect(order.clienteAprovou, isTrue);
    });

    test('calcula duracao a partir das datas da OS', () {
      final order = OrderModel.fromJson({
        'id': '1',
        'codigo_os': 'OS-1',
        'status': 'CONCLUIDO',
        'valor_final': 100,
        'data_inicio': '2026-07-29T10:00:00Z',
        'data_fim': '2026-07-29T11:30:00Z',
      });

      expect(order.minutosDuracaoEfetivos, 90);
      expect(order.duracaoLabel, '1h 30min');
    });

    test('usa duracao_minutos quando a API envia o campo', () {
      final order = OrderModel.fromJson({
        'id': '1',
        'codigo_os': 'OS-1',
        'status': 'AGENDADO',
        'valor_final': 100,
        'duracao_minutos': 45,
      });

      expect(order.duracaoLabel, '45min');
    });

    test('interpreta timestamp unix de data_agendada', () {
      final esperado = DateTime.utc(2026, 7, 29, 10);
      final order = OrderModel.fromJson({
        'id': '1',
        'codigo_os': 'OS-1',
        'status': 'AGENDADO',
        'valor_final': 100,
        'data_agendada': esperado.millisecondsSinceEpoch ~/ 1000,
      });

      expect(order.dataAgendada, esperado);
    });

    test('usa valores seguros para payload incompleto ou invalido', () {
      final order = OrderModel.fromJson({
        'valor_final': 'invalido',
        'data_inicio': 42,
        'endereco': 'invalido',
        'cliente_aprovou': 'invalido',
      });

      expect(order.id, isEmpty);
      expect(order.valorFinal, 0);
      expect(order.dataInicio, isNull);
      expect(order.enderecoLat, isNull);
      expect(order.clienteAprovou, isFalse);
      expect(order.enderecoCompleto, isEmpty);
    });

    test('criado_em sem fuso é UTC e sobrevive a comStatus', () {
      final order = OrderModel.fromJson({
        'id': 'o1',
        'status': 'AGUARDANDO_PAGAMENTO',
        'criado_em': '2026-10-11T01:30:00',
      });
      expect(order.criadoEm, DateTime.utc(2026, 10, 11, 1, 30).toLocal());
      expect(order.comStatus('PAGAMENTO_CONFIRMADO').criadoEm, order.criadoEm);
    });

    test('datas do serviço sem fuso são UTC', () {
      final order = OrderModel.fromJson({
        'id': 'o1',
        'status': 'AGENDADO',
        'data_agendada': '2026-10-14T12:00:00',
        'data_inicio': '2026-10-14T12:30:00',
        'data_fim': '2026-10-14T13:00:00',
      });
      expect(order.dataAgendada, DateTime.utc(2026, 10, 14, 12).toLocal());
      expect(order.dataInicio, DateTime.utc(2026, 10, 14, 12, 30).toLocal());
      expect(order.dataFim, DateTime.utc(2026, 10, 14, 13).toLocal());
    });
  });
}
