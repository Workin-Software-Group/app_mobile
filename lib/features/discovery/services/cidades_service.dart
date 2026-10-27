import '../../../core/network/api_client.dart';

class CidadesService {
  const CidadesService();

  Future<List<String>> listar(String estado) async {
    final resposta = await ApiClient.dio.get(
      '/locations/cities',
      queryParameters: {'estado': estado},
    );
    final corpo = resposta.data;
    final dados = corpo is Map ? corpo['data'] ?? corpo : corpo;
    if (dados is! List) return const [];
    return dados
        .map((cidade) => cidade.toString().trim())
        .where((cidade) => cidade.isNotEmpty)
        .toList(growable: false);
  }
}
