Map<String, dynamic> parseRequestMap(Object? responseData) {
  final response = _asStringMap(responseData);
  final data = _asStringMap(response?['data']) ?? response;
  final request = _asStringMap(data?['request']) ?? data;
  if (request == null) {
    throw const FormatException('Resposta de solicitacao invalida.');
  }
  return request;
}

List<Map<String, dynamic>> parseRequestList(Object? responseData, String key) {
  final response = _asStringMap(responseData);
  final data = response?['data'] ?? responseData;
  final dataMap = _asStringMap(data);
  final list = dataMap?[key] ?? dataMap?['data'] ?? data;
  if (list is! List) {
    throw const FormatException('Lista de solicitacoes invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;
