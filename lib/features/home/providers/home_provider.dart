import 'package:dio/dio.dart';
import '../../auth/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../proposals/models/proposal_model.dart';
import '../../discovery/models/provider_model.dart';
import '../../orders/models/order_model.dart';
import '../../requests/models/request_model.dart';
import '../../../core/network/api_client.dart';
import '../services/home_response_parser.dart';

class ProviderHomeData {
  final List<RequestModel> availableRequests;
  final double avaliacao;
  final int totalAvaliacoes;
  final int totalServicos;
  final double taxaCancelamento;
  final int tempoRespostaMinutos;
  final bool isAtivo;
  final String kycStatus;

  const ProviderHomeData({
    required this.availableRequests,
    required this.avaliacao,
    required this.totalAvaliacoes,
    required this.totalServicos,
    required this.taxaCancelamento,
    required this.tempoRespostaMinutos,
    required this.isAtivo,
    required this.kycStatus,
  });

  List<RequestModel> get openRequests => availableRequests
      .where((request) => request.normalizedStatus == 'ABERTA')
      .toList(growable: false);
}

// Each section loads independently and is discarded when the Home leaves scope.
final homeProvidersProvider = FutureProvider.autoDispose<List<ProviderModel>>((
  ref,
) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  final response = await ApiClient.dio.get(
    '/providers',
    queryParameters: {'order_by': 'avaliacao', 'limit': 10},
    cancelToken: cancelToken,
  );
  return homeListFromPayload(
    response.data,
    'providers',
  ).map(ProviderModel.fromJson).toList(growable: false);
});

final homeOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>((
  ref,
) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  final response = await ApiClient.dio.get(
    '/orders',
    queryParameters: {'status': 'AGENDADO,EM_ANDAMENTO', 'limit': 5},
    cancelToken: cancelToken,
  );
  return homeListFromPayload(
    response.data,
    'orders',
  ).map(OrderModel.fromJson).toList(growable: false);
});

final homeProposalsProvider = FutureProvider.autoDispose<List<ProposalModel>>((
  ref,
) async {
  ref.watch(authProvider.select((state) => state.user?.id));
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  final response = await ApiClient.dio.get(
    '/proposals',
    queryParameters: {'status': 'ENVIADA', 'limit': 10},
    cancelToken: cancelToken,
  );
  return homeListFromPayload(
    response.data,
    'proposals',
  ).map(ProposalModel.fromJson).toList(growable: false);
});

final providerHomeProvider = FutureProvider<ProviderHomeData>((ref) async {
  final dio = ApiClient.dio;
  final (requestsRes, providerRes, kycRes) = await (
    dio.get(
      '/requests/available',
      queryParameters: {'status': 'ABERTA', 'limit': 6},
    ),
    dio.get('/providers/me'),
    dio.get('/kyc/status'),
  ).wait;

  final providerData = homeMapFromPayload(providerRes.data);
  final kycData = homeMapFromPayload(kycRes.data);

  return ProviderHomeData(
    availableRequests: homeListFromPayload(
      requestsRes.data,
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
