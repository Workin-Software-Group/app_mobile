Map<String, dynamic> parseProviderMap(Object? responseData) {
  final envelope = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  final data = envelope is Map
      ? envelope['prestador'] ??
            envelope['provider'] ??
            envelope['profile'] ??
            envelope
      : envelope;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Resposta de prestador invalida.');
}

List<Map<String, dynamic>> parseProviderList(Object? responseData, String key) {
  final data = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  final list = data is Map
      ? data[key] ??
            data['data'] ??
            data['items'] ??
            data['results'] ??
            _providerListAlias(data, key)
      : data;
  if (list is! List) {
    throw const FormatException('Lista de prestadores invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Object? _providerListAlias(Map<dynamic, dynamic> data, String key) =>
    switch (key) {
      'services' => data['servicos'],
      'categories' => data['categorias'],
      'portfolio' => data['midias'] ?? data['fotos'],
      'reviews' => data['avaliacoes'],
      _ => null,
    };

double parseProviderDouble(Object? value) => switch (value) {
  num number => number.toDouble(),
  String text => double.tryParse(text.trim()) ?? 0,
  _ => 0,
};
