Map<String, dynamic> parseWalletMap(Object? responseData) {
  final data = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Resposta da carteira invalida.');
}

List<Map<String, dynamic>> parseWalletList(Object? responseData, String key) {
  final data = responseData is Map
      ? responseData['data'] ?? responseData
      : responseData;
  final list = data is Map ? data[key] ?? data['data'] : data;
  if (list is! List) {
    throw const FormatException('Lista da carteira invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}
