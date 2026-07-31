Map<String, dynamic> parseDisputeMap(Object? responseData) {
  final resposta = _asStringMap(responseData);
  final data = _asStringMap(resposta?['data']) ?? resposta;
  final disputa = _asStringMap(data?['dispute']) ?? data;

  if (disputa == null) {
    throw const FormatException('Resposta de disputa invalida.');
  }
  return disputa;
}

List<Map<String, dynamic>> parseDisputeList(Object? responseData) {
  final resposta = _asStringMap(responseData);
  final data = resposta?['data'] ?? responseData;
  final mapaData = _asStringMap(data);
  final lista = mapaData?['disputes'] ?? data;

  if (lista is! List) {
    throw const FormatException('Lista de disputas invalida.');
  }
  return lista
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;
