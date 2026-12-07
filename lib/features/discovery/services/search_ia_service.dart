import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/texto.dart';
import '../models/provider_model.dart';

class SearchIAResult {
  final String response;
  final String sessionId;
  final List<ProviderModel> providers;

  const SearchIAResult({
    required this.response,
    required this.sessionId,
    this.providers = const [],
  });

  factory SearchIAResult.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    return SearchIAResult(
      response: json['response']?.toString() ?? '',
      sessionId: json['session_id']?.toString() ?? 'default',
      providers: rawProviders is List
          ? rawProviders
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .map(ProviderModel.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

class RequestDraftResult {
  final String title;
  final String description;
  final String urgency;
  final String? categoryHint;

  const RequestDraftResult({
    required this.title,
    required this.description,
    required this.urgency,
    this.categoryHint,
  });

  factory RequestDraftResult.fromJson(Map<String, dynamic> json) {
    return RequestDraftResult(
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      urgency: json['urgency']?.toString() ?? 'MEDIA',
      categoryHint: json['category_hint']?.toString(),
    );
  }
}

class SearchIAService {
  const SearchIAService();

  Future<SearchIAResult> search({
    required String message,
    required String sessionId,
  }) async {
    final response = await ApiClient.dio.post(
      '/assistant/chat',
      data: {'message': message, 'session_id': sessionId},
      options: Options(receiveTimeout: const Duration(seconds: 75)),
    );
    return SearchIAResult.fromJson(_decodeResponse(response.data));
  }

  Future<SearchIAResult> searchProviders({
    required String message,
    required String sessionId,
    String? estado,
    String? cidade,
  }) async {
    final cidadePadrao = capitalizarCidade(cidade);
    final response = await ApiClient.dio.post(
      '/assistant/search/providers',
      data: {
        'message': message,
        'session_id': sessionId,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
        'cidade': ?cidadePadrao,
      },
      options: Options(receiveTimeout: const Duration(seconds: 75)),
    );
    return SearchIAResult.fromJson(_decodeResponse(response.data));
  }

  /// Busca com IA; se a IA responder sem prestadores estruturados, completa
  /// com a lista REST (mesma fonte usada na tela de busca).
  Future<SearchIAResult> searchProvidersComFallback({
    required String message,
    required String sessionId,
    String? estado,
    String? cidade,
  }) async {
    final result = await searchProviders(
      message: message,
      sessionId: sessionId,
      estado: estado,
      cidade: cidade,
    );
    if (result.providers.isNotEmpty || estado == null || estado.isEmpty) {
      return result;
    }
    try {
      final providers = await listProvidersRest(
        estado: estado,
        cidade: cidade,
        query: message,
      );
      if (providers.isEmpty) return result;
      return SearchIAResult(
        response: result.response,
        sessionId: result.sessionId,
        providers: providers,
      );
    } catch (_) {
      return result;
    }
  }

  /// Frase de IA não serve como `q` na busca REST; só termos curtos.
  static String? termoParaBuscaRest(String query) {
    final termo = query.trim();
    if (termo.isEmpty) return null;
    return termo.split(RegExp(r'\s+')).length > 3 ? null : termo;
  }

  Future<List<ProviderModel>> listProvidersRest({
    required String estado,
    String? cidade,
    String? query,
    int limit = 10,
  }) async {
    final termo = termoParaBuscaRest(query ?? '');
    final cidadePadrao = capitalizarCidade(cidade);
    final response = await ApiClient.dio.get(
      '/providers',
      queryParameters: {
        'limit': limit,
        'q': ?termo,
        'estado': estado,
        'cidade': ?cidadePadrao,
        'order_by': 'avaliacao',
      },
    );
    final body = response.data;
    final data = body is Map ? body['data'] ?? body : body;
    final list = data is Map ? data['providers'] ?? data['data'] ?? [] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .map(ProviderModel.fromJson)
        .toList(growable: false);
  }

  Future<RequestDraftResult> generateRequestDraft({
    required String message,
    required List<String> categories,
  }) async {
    final response = await ApiClient.dio.post(
      '/assistant/request-drafts',
      data: {'message': message, 'categories': categories},
      options: Options(receiveTimeout: const Duration(seconds: 75)),
    );
    return RequestDraftResult.fromJson(_decodeResponse(response.data));
  }

  Map<String, dynamic> _decodeResponse(Object? data) {
    if (data is! Map) {
      throw const FormatException('Resposta inesperada do servico de busca.');
    }
    final map = Map<String, dynamic>.from(data);
    final inner = map['data'];
    if (inner is Map) return Map<String, dynamic>.from(inner);
    return map;
  }
}
