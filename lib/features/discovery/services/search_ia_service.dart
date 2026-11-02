import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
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
    final response = await ApiClient.dio.post(
      '/assistant/search/providers',
      data: {
        'message': message,
        'session_id': sessionId,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
        if (cidade != null && cidade.isNotEmpty) 'cidade': cidade,
      },
      options: Options(receiveTimeout: const Duration(seconds: 75)),
    );
    return SearchIAResult.fromJson(_decodeResponse(response.data));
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
