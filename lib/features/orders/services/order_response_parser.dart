Map<String, dynamic> parseOrderMap(Object? responseData) {
  final response = _asStringMap(responseData);
  final data = _asStringMap(response?['data']) ?? response;
  final order = _asStringMap(data?['order']) ?? data;
  if (order == null) {
    throw const FormatException('Resposta de ordem de servico invalida.');
  }
  return order;
}

List<Map<String, dynamic>> parseOrderList(Object? responseData, String key) {
  final response = _asStringMap(responseData);
  final data = response?['data'] ?? responseData;
  final dataMap = _asStringMap(data);
  final list = dataMap?[key] ?? dataMap?['data'] ?? data;
  if (list is! List) {
    throw const FormatException('Lista de ordens de servico invalida.');
  }
  return list
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;
