import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/requests/models/request_model.dart';

void main() {
  test('RequestModel normaliza mapas e tipos variados', () {
    final request = RequestModel.fromJson({
      'id': 1,
      'titulo': 2,
      'categoria': <Object?, Object?>{'id': 3, 'nome': 'Limpeza'},
      'endereco': <Object?, Object?>{'id': 4, 'rua': 'Rua A', 'numero': 10},
      'cliente': <Object?, Object?>{'id': 5, 'nome': 'Ana'},
      'total_propostas': '7',
      'minha_proposta': <Object?, Object?>{'id': 8},
      'criado_em': '2026-07-29T10:00:00Z',
    });

    expect(request.id, '1');
    expect(request.titulo, '2');
    expect(request.categoriaId, '3');
    expect(request.enderecoId, '4');
    expect(request.clienteId, '5');
    expect(request.totalPropostas, 7);
    expect(request.minhaPropostaId, '8');
    expect(request.criadoEm!.toUtc(), DateTime.utc(2026, 7, 29, 10));
  });

  test('RequestModel usa valores seguros para payload invalido', () {
    final request = RequestModel.fromJson({
      'categoria': 'invalida',
      'total_propostas': <String>[],
      'criado_em': 42,
    });

    expect(request.id, isEmpty);
    expect(request.urgencia, 'MEDIA');
    expect(request.status, 'ABERTA');
    expect(request.totalPropostas, isNull);
    expect(request.criadoEm, isNull);
  });
}
