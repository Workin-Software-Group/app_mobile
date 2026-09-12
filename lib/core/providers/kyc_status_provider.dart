import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';

enum KycStatus {
  naoEnviado,
  pendente,
  aprovado,
  recusado;

  factory KycStatus.fromApi(Object? valor) {
    return switch (valor) {
      'PENDENTE' => pendente,
      'APROVADO' => aprovado,
      'RECUSADO' => recusado,
      _ => naoEnviado,
    };
  }
}

final kycStatusProvider = FutureProvider.autoDispose<KycStatus>((ref) async {
  final resposta = await ApiClient.dio.get<Map<String, dynamic>>('/kyc/status');
  final corpo = resposta.data;
  final dados = corpo?['data'] is Map<String, dynamic>
      ? corpo!['data'] as Map<String, dynamic>
      : corpo;
  return KycStatus.fromApi(dados?['status']);
});
