import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../auth/providers/auth_provider.dart';
import 'models/bank_account_model.dart';
import 'services/wallet_response_parser.dart';

export 'services/wallet_service.dart';

final bankAccountsProvider = FutureProvider<List<BankAccountModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/bank-accounts');
  return parseWalletList(res.data, '')
      .map(BankAccountModel.fromJson)
      .toList(growable: false);
});

/// Conta Pix ativa do prestador (saques são sempre via Pix no backend).
final pixAccountProvider = FutureProvider<BankAccountModel?>((ref) async {
  final contas = await ref.watch(bankAccountsProvider.future);
  return contas.isEmpty ? null : contas.first;
});
