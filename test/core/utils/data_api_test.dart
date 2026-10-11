import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/utils/data_api.dart';
import 'package:workin/features/proposals/models/proposal_model.dart';
import 'package:workin/features/requests/models/request_model.dart';

void main() {
  test('data sem fuso vinda da API é tratada como UTC', () {
    final d = dataDaApi('2026-10-11T01:30:00')!;
    expect(d.toUtc(), DateTime.utc(2026, 10, 11, 1, 30));
    expect(d.isUtc, isFalse, reason: 'devolve em horário local');
  });

  test('data com Z ou com deslocamento é respeitada', () {
    expect(
      dataDaApi('2026-10-11T01:30:00Z')!.toUtc(),
      DateTime.utc(2026, 10, 11, 1, 30),
    );
    expect(
      dataDaApi('2026-10-10T22:30:00-03:00')!.toUtc(),
      DateTime.utc(2026, 10, 11, 1, 30),
    );
  });

  test('microssegundos sem fuso também', () {
    expect(
      dataDaApi('2026-10-11T01:30:00.123456')!.toUtc(),
      DateTime.utc(2026, 10, 11, 1, 30, 0, 123, 456),
    );
  });

  test('valores inválidos → null; DateTime passa direto', () {
    expect(dataDaApi(null), isNull);
    expect(dataDaApi('xx'), isNull);
    final agora = DateTime(2026);
    expect(dataDaApi(agora), agora);
  });

  test('modelos de solicitação e proposta usam a regra', () {
    final r = RequestModel.fromJson({
      'id': '1',
      'titulo': 't',
      'criado_em': '2026-10-11T01:30:00',
    });
    expect(r.criadoEm!.toUtc(), DateTime.utc(2026, 10, 11, 1, 30));
    final p = ProposalModel.fromJson({
      'id': 'p',
      'valor': 1,
      'criado_em': '2026-10-11T01:30:00',
    });
    expect(p.criadoEm!.toUtc(), DateTime.utc(2026, 10, 11, 1, 30));
  });
}
