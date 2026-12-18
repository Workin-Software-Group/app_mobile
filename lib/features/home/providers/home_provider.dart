import 'package:dio/dio.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/local_cadastro.dart';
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
  final int? servicosConcluidos;
  final double? taxaAceite;
  final bool isAtivo;
  final String kycStatus;
  final bool semEndereco;

  const ProviderHomeData({
    required this.availableRequests,
    required this.avaliacao,
    required this.totalAvaliacoes,
    required this.servicosConcluidos,
    required this.taxaAceite,
    required this.isAtivo,
    required this.kycStatus,
    this.semEndereco = false,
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
  final local = await ref.watch(localCadastroProvider.future);
  if (local == null) return const [];
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  final response = await ApiClient.dio.get(
    '/providers',
    queryParameters: {
      'order_by': 'avaliacao',
      'limit': 10,
      'estado': local.estado,
    },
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
  ref.watch(currentUserProvider.select((user) => user?.id));
  final dio = ApiClient.dio;
  final local = await ref.watch(localCadastroProvider.future);
  final pedidos = local == null
      ? Future<Response<dynamic>?>.value(null)
      : dio.get<dynamic>(
          '/requests/available',
          queryParameters: {
            'status': 'ABERTA',
            'limit': 6,
            'estado': local.estado,
          },
        );
  final (requestsRes, providerRes, kycRes) = await (
    pedidos,
    dio.get('/providers/me'),
    dio.get('/kyc/status'),
  ).wait;

  final providerData = homeMapFromPayload(providerRes.data);
  final desempenho = providerData['desempenho'];
  final concluidos = desempenho is Map
      ? desempenho['servicos_concluidos']
      : null;
  final taxaAceite = desempenho is Map ? desempenho['taxa_aceite'] : null;
  final kycData = homeMapFromPayload(kycRes.data);

  return ProviderHomeData(
    semEndereco: local == null,
    availableRequests: requestsRes == null
        ? const []
        : homeListFromPayload(
            requestsRes.data,
            'requests',
          ).map(RequestModel.fromJson).toList(growable: false),
    avaliacao: homeDoubleFromValue(providerData['avaliacao']),
    totalAvaliacoes: homeIntFromValue(providerData['total_avaliacoes']),
    servicosConcluidos: concluidos is num ? concluidos.toInt() : null,
    taxaAceite: taxaAceite is num ? taxaAceite.toDouble() : null,
    isAtivo: homeBoolFromValue(providerData['is_ativo'], fallback: true),
    kycStatus: homeStringFromValue(kycData['status'], fallback: 'NAO_ENVIADO'),
  );
});
