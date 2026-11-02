import 'package:flutter_test/flutter_test.dart';
import 'package:workin/features/orders/models/pix_payment_model.dart';

Map<String, dynamic> _json({
  String status = 'pending',
  String? ordemStatus = 'AGUARDANDO_PAGAMENTO',
  String? expiraEm = '2026-11-02T12:30:00Z',
}) => {
  'id': 'pay-1',
  'ordem_servico_id': 'os-1',
  'status': status,
  'valor_servico': 100.0,
  'taxa_cliente': 2.5,
  'taxa_cliente_percentual': 2.5,
  'valor_total': 102.5,
  'qr_code': '00020126PIX',
  'qr_code_base64': 'iVBORw0KGgo=',
  'expira_em': expiraEm,
  'ordem_servico_status': ordemStatus,
  'simulado': false,
};

void main() {
  test('lê valores e expiração do servidor', () {
    final pix = PixPaymentModel.fromJson(_json());

    expect(pix.valorServico, 100.0);
    expect(pix.taxaCliente, 2.5);
    expect(pix.valorTotal, 102.5);
    expect(pix.qrCode, '00020126PIX');
    expect(pix.expiraEm, DateTime.utc(2026, 11, 2, 12, 30).toLocal());
    expect(pix.isPendente, isTrue);
    expect(pix.isAprovado, isFalse);
  });

  test('aceita valores numéricos enviados como texto', () {
    final pix = PixPaymentModel.fromJson({..._json(), 'valor_total': '102.50'});
    expect(pix.valorTotal, 102.5);
  });

  test('pago quando o servidor aprova ou a OS já saiu de aguardando', () {
    expect(
      PixPaymentModel.fromJson(_json(status: 'approved')).isAprovado,
      isTrue,
    );
    expect(
      PixPaymentModel.fromJson(_json(ordemStatus: 'AGENDADO')).isAprovado,
      isTrue,
    );
    expect(
      PixPaymentModel.fromJson(
        _json(ordemStatus: 'AGUARDANDO_AGENDAMENTO'),
      ).isAprovado,
      isFalse,
    );
    expect(
      PixPaymentModel.fromJson(
        _json(status: 'cancelled', ordemStatus: 'CANCELADO'),
      ).isAprovado,
      isFalse,
    );
  });

  test('cancelado ou recusado precisa de um novo Pix', () {
    expect(
      PixPaymentModel.fromJson(_json(status: 'cancelled')).isEncerrado,
      isTrue,
    );
    expect(
      PixPaymentModel.fromJson(_json(status: 'rejected')).isEncerrado,
      isTrue,
    );
    expect(PixPaymentModel.fromJson(_json()).isEncerrado, isFalse);
  });

  test('expira pelo relógio e nunca mostra tempo negativo', () {
    final pix = PixPaymentModel.fromJson(_json());
    final expira = pix.expiraEm!;

    expect(pix.expirouEm(expira.subtract(const Duration(seconds: 1))), isFalse);
    expect(pix.expirouEm(expira), isTrue);
    expect(
      pix.tempoRestante(
        expira.subtract(const Duration(minutes: 29, seconds: 5)),
      ),
      const Duration(minutes: 29, seconds: 5),
    );
    expect(
      pix.tempoRestante(expira.add(const Duration(minutes: 1))),
      Duration.zero,
    );
  });

  test('formata percentual e contagem', () {
    expect(formatarPercentual(2.5), '2,5%');
    expect(formatarPercentual(3), '3%');
    expect(formatarContagem(const Duration(minutes: 29, seconds: 5)), '29:05');
    expect(formatarContagem(Duration.zero), '00:00');
  });
}
