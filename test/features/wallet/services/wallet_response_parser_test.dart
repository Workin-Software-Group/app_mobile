import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/wallet/services/wallet_response_parser.dart';

void main() {
  test('extrai mapa da carteira', () {
    expect(
      parseWalletMap({
        'data': {'saldo': 1},
      })['saldo'],
      1,
    );
  });

  test('extrai transacoes e ignora itens invalidos', () {
    final items = parseWalletList({
      'data': {
        'transactions': [
          {'id': 1},
          null,
          'invalida',
        ],
      },
    }, 'transactions');
    expect(items, hasLength(1));
  });

  test('rejeita formatos inesperados', () {
    expect(() => parseWalletMap(<String>[]), throwsFormatException);
    expect(
      () => parseWalletList({'data': {}}, 'transactions'),
      throwsFormatException,
    );
  });
}
