import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/pix_payment_model.dart';

PixPaymentModel _parse(Object? responseData) {
  final response = responseData is Map ? responseData : null;
  final data = response?['data'];
  if (data is! Map) {
    throw const FormatException('Resposta de pagamento inválida.');
  }
  return PixPaymentModel.fromJson(Map<String, dynamic>.from(data));
}

/// Gera o Pix da OS. Chamar de novo devolve o mesmo código enquanto ele for válido,
/// então tocar duas vezes no botão (ou reabrir a tela) não cria cobrança nova.
Future<PixPaymentModel> criarPix(String orderId) async {
  try {
    final res = await ApiClient.dio.post(
      '/payments/pix',
      data: {'ordem_servico_id': orderId},
    );
    return _parse(res.data);
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}

/// Status atual da cobrança. Enquanto pendente, o servidor também consulta o
/// Mercado Pago, então a confirmação não depende só do webhook.
Future<PixPaymentModel> buscarPix(String paymentId) async {
  try {
    final res = await ApiClient.dio.get(
      '/payments/${Uri.encodeComponent(paymentId)}',
    );
    return _parse(res.data);
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}

/// Só funciona em ambiente de desenvolvimento (servidor com simulação ligada).
Future<PixPaymentModel> simularAprovacaoPix(String paymentId) async {
  try {
    final res = await ApiClient.dio.post(
      '/payments/${Uri.encodeComponent(paymentId)}/simulate-approval',
    );
    return _parse(res.data);
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}
