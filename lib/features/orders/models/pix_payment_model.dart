import '../../../core/utils/data_api.dart';

/// Cobrança Pix de uma OS, como devolvida por `POST /payments/pix` e `GET /payments/{id}`.
///
/// Todos os valores vêm do servidor: o app nunca calcula taxa nem total.
class PixPaymentModel {
  final String id;
  final String ordemServicoId;
  final String status;
  final double valorServico;
  final double taxaCliente;
  final double taxaClientePercentual;
  final double valorTotal;
  final String? qrCode;
  final String? qrCodeBase64;
  final String? ticketUrl;
  final DateTime? expiraEm;
  final String? ordemServicoStatus;
  final bool simulado;

  const PixPaymentModel({
    required this.id,
    required this.ordemServicoId,
    required this.status,
    required this.valorServico,
    required this.taxaCliente,
    required this.taxaClientePercentual,
    required this.valorTotal,
    this.qrCode,
    this.qrCodeBase64,
    this.ticketUrl,
    this.expiraEm,
    this.ordemServicoStatus,
    this.simulado = false,
  });

  factory PixPaymentModel.fromJson(Map<String, dynamic> json) {
    return PixPaymentModel(
      id: json['id']?.toString() ?? '',
      ordemServicoId: json['ordem_servico_id']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      valorServico: _asDouble(json['valor_servico']),
      taxaCliente: _asDouble(json['taxa_cliente']),
      taxaClientePercentual: _asDouble(json['taxa_cliente_percentual']),
      valorTotal: _asDouble(json['valor_total']),
      qrCode: _asNullableString(json['qr_code']),
      qrCodeBase64: _asNullableString(json['qr_code_base64']),
      ticketUrl: _asNullableString(json['ticket_url']),
      expiraEm: dataDaApi(json['expira_em']),
      ordemServicoStatus: _asNullableString(json['ordem_servico_status']),
      simulado: json['simulado'] == true,
    );
  }

  bool get isPendente => status == 'pending';

  /// Pago e confirmado pelo servidor (a OS só muda de status depois disso).
  bool get isAprovado =>
      status == 'approved' ||
      (ordemServicoStatus != null &&
          ordemServicoStatus != 'AGUARDANDO_AGENDAMENTO' &&
          ordemServicoStatus != 'AGUARDANDO_PAGAMENTO' &&
          ordemServicoStatus != 'CANCELADO');

  /// O código não pode mais ser pago: é preciso gerar outro.
  bool get isEncerrado => status == 'cancelled' || status == 'rejected';

  bool expirouEm(DateTime agora) =>
      isPendente && expiraEm != null && !agora.isBefore(expiraEm!);

  Duration tempoRestante(DateTime agora) {
    if (expiraEm == null) return Duration.zero;
    final restante = expiraEm!.difference(agora);
    return restante.isNegative ? Duration.zero : restante;
  }
}

/// "Taxa Workin (2,5%)": percentual no formato brasileiro, sem casas decimais sobrando.
String formatarPercentual(double valor) {
  final texto = valor == valor.roundToDouble()
      ? valor.toStringAsFixed(0)
      : valor.toStringAsFixed(1);
  return '${texto.replaceAll('.', ',')}%';
}

/// "29:05": contagem regressiva até o Pix vencer.
String formatarContagem(Duration restante) {
  final minutos = restante.inMinutes;
  final segundos = restante.inSeconds % 60;
  return '${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}';
}

double _asDouble(Object? value) => switch (value) {
  num n => n.toDouble(),
  String s => double.tryParse(s) ?? 0,
  _ => 0,
};

String? _asNullableString(Object? value) {
  final texto = value?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}
