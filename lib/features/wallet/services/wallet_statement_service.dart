import '../../../core/network/api_client.dart';
import '../models/wallet_model.dart';
import 'wallet_response_parser.dart';

/// Carrega o extrato da carteira com paginação para montar gráficos e listas.
Future<List<TransactionModel>> carregarExtratoCarteira({
  int limitePorPagina = 100,
  int maxPaginas = 8,
}) async {
  final acumulado = <TransactionModel>[];
  String? cursor;

  for (var pagina = 0; pagina < maxPaginas; pagina++) {
    final resposta = await ApiClient.dio.get(
      '/wallet/statement',
      queryParameters: {
        'limit': limitePorPagina,
        if (cursor != null) 'cursor': cursor,
      },
    );
    final itens = parseWalletList(resposta.data, '')
      .map(TransactionModel.fromJson)
      .toList(growable: false);
    acumulado.addAll(itens);

    final meta = resposta.data?['meta'];
    if (meta is! Map || meta['has_more'] != true) break;
    final proximo = meta['next_cursor']?.toString();
    if (proximo == null || proximo.isEmpty) break;
    cursor = proximo;
  }

  return acumulado;
}
