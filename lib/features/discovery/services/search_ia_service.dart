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
                .whereType<Map<String, dynamic>>()
                .map(ProviderModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class SearchIAService {
  const SearchIAService();

  Future<SearchIAResult> search({
    required String message,
    required String sessionId,
  }) async {
    final response = await SearchIAClient.dio.post(
      '/chat/',
      data: {'message': message, 'session_id': sessionId},
    );
    return SearchIAResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SearchIAResult> searchProviders({
    required String message,
    required String sessionId,
  }) async {
    final response = await SearchIAClient.dio.post(
      '/search/providers',
      data: {'message': message, 'session_id': sessionId},
    );
    return SearchIAResult.fromJson(response.data as Map<String, dynamic>);
  }
}
