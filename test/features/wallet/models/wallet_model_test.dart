import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/wallet/models/wallet_model.dart';

void main() {
  test('WalletModel converte saldos enviados como texto', () {
    final wallet = WalletModel.fromJson({
      'saldo': '100.50',
      'saldo_bloqueado': 20,
    });
    expect(wallet.saldo, 100.50);
    expect(wallet.saldoBloqueado, 20);
    expect(wallet.saldoTotal, 120.50);
  });

  test('TransactionModel normaliza dados aninhados e invalidos', () {
    final transaction = TransactionModel.fromJson({
      'id': 1,
      'valor': '75.25',
      'ordem_servico': <Object?, Object?>{'id': 2, 'codigo_os': 3},
      'criado_em': 'invalida',
    });
    expect(transaction.id, '1');
    expect(transaction.valor, 75.25);
    expect(transaction.osId, '2');
    expect(transaction.codigoOs, '3');
    expect(transaction.criadoEm, isNull);
  });
}
