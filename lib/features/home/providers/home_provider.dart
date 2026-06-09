import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../orders/models/order_model.dart';
import '../../proposals/models/proposal_model.dart';
import '../../discovery/models/provider_model.dart';
import '../../../core/network/api_client.dart';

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
  final List<dynamic> availableRequests;
  final double avaliacao;
  final int totalServicos;
  final double taxaCancelamento;
  final bool isAtivo;
  final String kycStatus;

  const ProviderHomeData({
    required this.todayOrders,
    required this.availableRequests,
    required this.avaliacao,
    required this.totalServicos,
    required this.taxaCancelamento,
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
    dio.get(
      '/providers',
      queryParameters: {'order_by': 'relevancia', 'limit': 100},
    ),
  ]);

  final ordersData = futures[0].data['data'] ?? futures[0].data;
  final proposalsData = futures[1].data['data'] ?? futures[1].data;
  final providersData = futures[2].data['data'] ?? futures[2].data;

  return ClientHomeData(
    activeOrders: _listFromPayload(
      ordersData,
      'orders',
    ).map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList(),
    pendingProposals: _listFromPayload(
      proposalsData,
      'proposals',
    ).map((e) => ProposalModel.fromJson(e as Map<String, dynamic>)).toList(),
    featuredProviders: _listFromPayload(
      providersData,
      'providers',
    ).map((e) => ProviderModel.fromJson(e as Map<String, dynamic>)).toList(),
  );
});

final providerHomeProvider = FutureProvider<ProviderHomeData>((ref) async {
  final dio = ApiClient.dio;
  final today = DateTime.now().toIso8601String().split('T')[0];
  final futures = await Future.wait([
    dio.get(
      '/orders',
      queryParameters: {'status': 'AGENDADO', 'data': today, 'limit': 10},
    ),
    dio.get('/requests/available', queryParameters: {'limit': 3}),
    dio.get('/providers/me'),
    dio.get('/kyc/status'),
  ]);

  final ordersData = futures[0].data['data'] ?? futures[0].data;
  final requestsData = futures[1].data['data'] ?? futures[1].data;
  final providerData = futures[2].data['data'] ?? futures[2].data;
  final kycData = futures[3].data['data'] ?? futures[3].data;

  return ProviderHomeData(
    todayOrders: _listFromPayload(
      ordersData,
      'orders',
    ).map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList(),
    availableRequests: _listFromPayload(requestsData, 'requests'),
    avaliacao: (providerData['avaliacao'] ?? 0).toDouble(),
    totalServicos: providerData['total_servicos'] ?? 0,
    taxaCancelamento: (providerData['taxa_cancelamento'] ?? 0).toDouble(),
    isAtivo: providerData['is_ativo'] ?? true,
    kycStatus: kycData['status'] ?? 'NAO_ENVIADO',
  );
});

List<dynamic> _listFromPayload(dynamic payload, String key) {
  if (payload is List<dynamic>) return payload;
  if (payload is Map<String, dynamic>) {
    final value = payload[key];
    if (value is List<dynamic>) return value;
  }
  return const [];
}
