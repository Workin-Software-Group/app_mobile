import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../auth/providers/auth_provider.dart';
import 'models/bank_account_model.dart';
import 'models/wallet_model.dart';
import 'services/wallet_response_parser.dart';
import 'services/wallet_statement_service.dart';

final walletProvider = FutureProvider<WalletModel>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/wallet');
  return WalletModel.fromJson(parseWalletMap(res.data));
});

final bankAccountsProvider = FutureProvider<List<BankAccountModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final res = await ApiClient.dio.get('/bank-accounts');
  return parseWalletList(res.data, '')
      .map(BankAccountModel.fromJson)
      .toList(growable: false);
});

final transactionsProvider = FutureProvider<List<TransactionModel>>((ref) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  return carregarExtratoCarteira();
});

/// Conta Pix ativa do prestador (saques são sempre via Pix no backend).
final pixAccountProvider = FutureProvider<BankAccountModel?>((ref) async {
  final contas = await ref.watch(bankAccountsProvider.future);
  return contas.isEmpty ? null : contas.first;
});
