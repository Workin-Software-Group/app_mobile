import '../../../core/network/api_client.dart';

class SearchIAResult {
  final String response;
  final String sessionId;

  const SearchIAResult({required this.response, required this.sessionId});

  factory SearchIAResult.fromJson(Map<String, dynamic> json) {
    return SearchIAResult(
      response: json['response']?.toString() ?? '',
      sessionId: json['session_id']?.toString() ?? 'default',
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
}
