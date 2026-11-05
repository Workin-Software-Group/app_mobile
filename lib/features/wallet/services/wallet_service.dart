import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/wallet_model.dart';
import 'wallet_response_parser.dart';

final walletProvider = FutureProvider<WalletModel>((ref) async {
  // Recarrega ao trocar de conta, para não mostrar o saldo de outra pessoa.
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/wallet');
  return WalletModel.fromJson(parseWalletMap(res.data));
});

final movementsProvider = FutureProvider<List<MovementModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get(
    '/wallet/statement',
    queryParameters: {'limit': 30},
  );
  return parseWalletList(
    res.data,
    'movimentos',
  ).map(MovementModel.fromJson).toList(growable: false);
});

final withdrawalsProvider = FutureProvider<List<WithdrawalModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get(
    '/withdrawals',
    queryParameters: {'limit': 5},
  );
  return parseWalletList(
    res.data,
    'saques',
  ).map(WithdrawalModel.fromJson).toList(growable: false);
});

final withdrawalProvider = FutureProvider.family<WithdrawalModel, String>((
  ref,
  id,
) async {
  final res = await ApiClient.dio.get(
    '/withdrawals/${Uri.encodeComponent(id)}',
  );
  return WithdrawalModel.fromJson(parseWalletMap(res.data));
});

/// A chave Pix ativa, ou null se o usuário ainda não cadastrou.
final pixKeyProvider = FutureProvider<PixKeyModel?>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/bank-accounts');
  final contas = parseWalletList(res.data, 'contas');
  return contas.isEmpty ? null : PixKeyModel.fromJson(contas.first);
});

Future<PixKeyModel> salvarChavePix({
  required String tipoChave,
  required String chave,
  required String titular,
  required String cpfCnpj,
}) async {
  try {
    final res = await ApiClient.dio.post(
      '/bank-accounts',
      data: {
        'tipo_chave': tipoChave,
        'chave': chave,
        'titular': titular,
        'cpf_cnpj': cpfCnpj,
      },
    );
    return PixKeyModel.fromJson(parseWalletMap(res.data));
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}

/// [centavos] evita arredondamento: o valor segue para a API como texto ("500.00").
Future<WithdrawalModel> solicitarSaque({
  required int centavos,
  required String contaId,
}) async {
  final reais = centavos ~/ 100;
  final resto = (centavos % 100).toString().padLeft(2, '0');
  try {
    final res = await ApiClient.dio.post(
      '/withdrawals',
      data: {'valor': '$reais.$resto', 'conta_bancaria_id': contaId},
    );
    return WithdrawalModel.fromJson(parseWalletMap(res.data));
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}
