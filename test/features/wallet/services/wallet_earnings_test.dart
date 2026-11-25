import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/wallet/models/wallet_model.dart';
import 'package:workin/features/wallet/services/wallet_earnings.dart';

void main() {
  test('resumo de ganhos soma liberações no período', () {
    final referencia = DateTime(2026, 5, 15, 12);
    final movimentos = [
      TransactionModel(
        id: '1',
        tipo: 'LIBERACAO_ESCROW',
        valor: 120,
        status: '',
        criadoEm: DateTime(2026, 5, 14, 10),
      ),
      TransactionModel(
        id: '2',
        tipo: 'LIBERACAO_ESCROW',
        valor: 80,
        status: '',
        criadoEm: DateTime(2026, 5, 15, 18),
      ),
      TransactionModel(
        id: '3',
        tipo: 'SAQUE',
        valor: -50,
        status: '',
        criadoEm: DateTime(2026, 5, 15, 19),
      ),
    ];

    final resumo = calcularResumoGanhos(
      movimentos,
      PeriodoGanhos.dia,
      referencia,
    );

    expect(resumo.total, 200);
    expect(resumo.barras.length, 7);
    expect(resumo.barras.last.valor, 80);
  });
}