import '../network/api_client.dart';

String? urlMidiaPortfolio(Map<String, dynamic> item) {
  final candidatos = <Object?>[
    item['url'],
    item['imagem_url'],
    item['imagem'],
    item['arquivo_url'],
    item['url_arquivo'],
    item['foto_url'],
    item['midia_url'],
    item['path'],
    item['arquivo'],
  ];

  for (final candidato in candidatos) {
    if (candidato is Map) {
      final aninhada = urlMidiaPortfolio(
        candidato.map((key, value) => MapEntry(key.toString(), value)),
      );
      if (aninhada != null) return aninhada;
      continue;
    }
    final resolvida = resolverUrlMidia(candidato?.toString());
    if (resolvida != null) return resolvida;
  }
  return null;
}

String? resolverUrlMidia(String? valor) {
  final texto = valor?.trim();
  if (texto == null || texto.isEmpty) return null;

  final absoluta = Uri.tryParse(texto);
  if (absoluta != null &&
      (absoluta.scheme == 'http' || absoluta.scheme == 'https') &&
      absoluta.host.isNotEmpty) {
    return texto;
  }

  final base = Uri.parse(ApiClient.baseUrl);
  final origem = Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
  );
  if (texto.startsWith('/')) return origem.resolve(texto).toString();
  return origem.resolve('/$texto').toString();
}

bool ehUrlMesmaApi(String url) {
  final midia = Uri.tryParse(url);
  final api = Uri.tryParse(ApiClient.baseUrl);
  return midia != null &&
      api != null &&
      midia.host.isNotEmpty &&
      midia.host == api.host;
}
