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

  test('saque mínimo e prazo vêm do servidor, com padrão se faltarem', () {
    final wallet = WalletModel.fromJson({
      'saldo': 0,
      'saldo_bloqueado': 0,
      'saque_minimo': 30,
      'saque_prazo_dias_uteis': 3,
    });
    expect(wallet.saqueMinimo, 30);
    expect(wallet.saquePrazoDiasUteis, 3);
    expect(WalletModel.fromJson({}).saqueMinimo, 20);
  });

  test('MovementModel usa o sinal do valor e dá nome ao tipo', () {
    final saque = MovementModel.fromJson({
      'id': 1,
      'tipo': 'SAQUE',
      'valor': -50,
      'criado_em': '2026-11-05T10:00:00',
    });
    expect(saque.isCredito, isFalse);
    expect(saque.titulo, 'Saque');
    expect(saque.criadoEm, DateTime.utc(2026, 11, 5, 10).toLocal());
    final liberado = MovementModel.fromJson({
      'tipo': 'LIBERACAO_ESCROW',
      'valor': '100.00',
    });
    expect(liberado.isCredito, isTrue);
    expect(liberado.titulo, 'Pagamento liberado');
    expect(
      MovementModel.fromJson({'tipo': 'AJUSTE_ADMIN_CREDITO'}).titulo,
      'Ajuste da Workin',
    );
  });

  test('PixKeyModel sabe quando está em carência', () {
    final chave = PixKeyModel.fromJson({
      'id': 'c',
      'tipo_chave': 'EMAIL',
      'chave_mascarada': 'an***@x.com',
      'titular': 'Ana',
      'liberada_em': '2026-11-05T10:00:00Z',
    });
    expect(chave.tipoLabel, 'E-mail');
    expect(chave.emCarencia(DateTime.utc(2026, 11, 5, 9)), isTrue);
    expect(chave.emCarencia(DateTime.utc(2026, 11, 5, 11)), isFalse);
  });

  test('WithdrawalModel agrupa os status', () {
    WithdrawalModel saque(String status) =>
        WithdrawalModel.fromJson({'id': 's', 'valor': 10, 'status': status});
    expect(saque('SOLICITADO').emAndamento, isTrue);
    expect(saque('EM_PROCESSAMENTO').emAndamento, isTrue);
    expect(saque('CONCLUIDO').concluido, isTrue);
    expect(saque('FALHOU').falhou, isTrue);
    expect(saque('CANCELADO').falhou, isTrue);
  });
}
