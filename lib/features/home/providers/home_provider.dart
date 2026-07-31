import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../orders/models/order_model.dart';
import '../../proposals/models/proposal_model.dart';
import '../../discovery/models/provider_model.dart';
import '../../requests/models/request_model.dart';
import '../../../core/network/api_client.dart';
import '../services/home_response_parser.dart';

class ClientHomeData {
  final List<OrderModel> activeOrders;
  final List<ProposalModel> pendingProposals;
  final List<ProviderModel> featuredProviders;

  const ClientHomeData({
    required this.activeOrders,
    required this.pendingProposals,
    required this.featuredProviders,
  });
}

class ProviderHomeData {
  final List<OrderModel> todayOrders;
  final List<RequestModel> availableRequests;
  final double avaliacao;
  final int totalAvaliacoes;
  final int totalServicos;
  final double taxaCancelamento;
  final int tempoRespostaMinutos;
  final bool isAtivo;
  final String kycStatus;

  const ProviderHomeData({
    required this.todayOrders,
    required this.availableRequests,
    required this.avaliacao,
    required this.totalAvaliacoes,
    required this.totalServicos,
    required this.taxaCancelamento,
    required this.tempoRespostaMinutos,
    required this.isAtivo,
    required this.kycStatus,
  });
}

final clientHomeProvider = FutureProvider<ClientHomeData>((ref) async {
  final dio = ApiClient.dio;
  final futures = await Future.wait([
    dio.get(
      '/orders',
      queryParameters: {'status': 'AGENDADO,EM_ANDAMENTO', 'limit': 5},
    ),
    dio.get('/proposals', queryParameters: {'status': 'ENVIADA', 'limit': 10}),
    _loadAllProviders(),
  ]);

  final ordersResponse = futures[0] as dynamic;
  final proposalsResponse = futures[1] as dynamic;
  final providers = futures[2] as List<ProviderModel>;

  return ClientHomeData(
    activeOrders: homeListFromPayload(
      ordersResponse.data,
      'orders',
    ).map(OrderModel.fromJson).toList(growable: false),
    pendingProposals: homeListFromPayload(
      proposalsResponse.data,
      'proposals',
    ).map(ProposalModel.fromJson).toList(growable: false),
    featuredProviders: providers,
  );
});

Future<List<ProviderModel>> _loadAllProviders() async {
  final providers = <ProviderModel>[];
  final processedCursors = <String>{};
  String? cursor;

  do {
    final queryParameters = <String, dynamic>{
      'order_by': 'criado_em',
      'limit': 100,
    };
    if (cursor != null) {
      queryParameters['cursor'] = cursor;
    }

    final res = await ApiClient.dio.get(
      '/providers',
      queryParameters: queryParameters,
    );
    providers.addAll(
      homeListFromPayload(res.data, 'providers').map(ProviderModel.fromJson),
    );

    final meta = res.data is Map ? res.data['meta'] : null;
    final nextCursor = meta is Map
        ? homeStringFromValue(meta['next_cursor'])
        : '';
    cursor = nextCursor.isEmpty || !processedCursors.add(nextCursor)
        ? null
        : nextCursor;
  } while (cursor != null && cursor.isNotEmpty);

  return providers;
}

final providerHomeProvider = FutureProvider<ProviderHomeData>((ref) async {
  final dio = ApiClient.dio;
  final futures = await Future.wait([
    dio.get(
      '/orders',
      queryParameters: {'role': 'provider', 'status': 'AGENDADO', 'limit': 20},
    ),
    dio.get('/requests/available', queryParameters: {'limit': 6}),
    dio.get('/providers/me'),
    dio.get('/kyc/status'),
  ]);

  final providerData = homeMapFromPayload(futures[2].data);
  final kycData = homeMapFromPayload(futures[3].data);

  final today = DateTime.now();
  final allOrders = homeListFromPayload(
    futures[0].data,
    'orders',
  ).map(OrderModel.fromJson).toList(growable: false);
  final todayOrders = allOrders.where((o) {
    final d = o.dataAgendada;
    return d != null &&
        d.year == today.year &&
        d.month == today.month &&
        d.day == today.day;
  }).toList();

  return ProviderHomeData(
    todayOrders: todayOrders,
    availableRequests: homeListFromPayload(
      futures[1].data,
      'requests',
    ).map(RequestModel.fromJson).toList(growable: false),
    avaliacao: homeDoubleFromValue(providerData['avaliacao']),
    totalAvaliacoes: homeIntFromValue(providerData['total_avaliacoes']),
    totalServicos: homeIntFromValue(providerData['total_servicos']),
    taxaCancelamento: homeDoubleFromValue(providerData['taxa_cancelamento']),
    tempoRespostaMinutos: homeIntFromValue(
      providerData['tempo_resposta_minutos'],
    ),
    isAtivo: homeBoolFromValue(providerData['is_ativo'], fallback: true),
    kycStatus: homeStringFromValue(kycData['status'], fallback: 'NAO_ENVIADO'),
  );
});
